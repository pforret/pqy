#!/usr/bin/env bash
# bash_unit tests for pqy.sh (https://github.com/pgrange/bash_unit)
# pqy.sh is sourced as a library: when sourced, it does not run Script:main.
# Fixtures (keys, certificates, configs) are generated at runtime in a temp folder.

setup_suite() {
  # shellcheck disable=SC1091
  source "../pqy.sh" || exit 1
  FIX=$(mktemp -d "${TMPDIR:-/tmp}/pqy_test.XXXXXX")
  export FIX
  TMP_DIR="$FIX/tmp"
  mkdir -p "$TMP_DIR"

  # SSH public keys
  mkdir -p "$FIX/ssh_mixed" "$FIX/ssh_curves"
  ssh-keygen -q -t ed25519 -N "" -f "$FIX/ssh_mixed/id_ed25519" -C "t1"
  ssh-keygen -q -t ecdsa -b 256 -N "" -f "$FIX/ssh_mixed/id_ecdsa256" -C "t2"
  ssh-keygen -q -t ecdsa -b 384 -N "" -f "$FIX/ssh_mixed/id_ecdsa384" -C "t3"
  ssh-keygen -q -t rsa -b 2048 -N "" -f "$FIX/ssh_mixed/id_rsa2048" -C "t4"
  ssh-keygen -q -t rsa -b 3072 -N "" -f "$FIX/ssh_mixed/id_rsa3072" -C "t5"
  cp "$FIX/ssh_mixed/id_ed25519.pub" "$FIX/ssh_curves/"
  cp "$FIX/ssh_mixed/id_ecdsa256.pub" "$FIX/ssh_curves/"

  # ssh_config samples
  printf 'Host old\n  HostName old.example\n  PubkeyAcceptedAlgorithms +ssh-rsa\n' >"$FIX/ssh_config_rsa"
  printf 'Host classic\n  KexAlgorithms curve25519-sha256\n' >"$FIX/ssh_config_kex"
  printf 'Host fine\n  KexAlgorithms +diffie-hellman-group14-sha256\n  User me\n' >"$FIX/ssh_config_ok"

  # certificate chains: P-256 CA -> P-384 leaf, and P-384 CA -> P-256 leaf
  pqy_test_ca "$FIX/ca256" prime256v1
  pqy_test_ca "$FIX/ca384" secp384r1
  pqy_test_leaf "$FIX/leaf384" secp384r1 "$FIX/ca256"
  pqy_test_leaf "$FIX/leaf256" prime256v1 "$FIX/ca384"
  cat "$FIX/leaf384.crt" "$FIX/ca256.crt" >"$FIX/chain_p256ca.pem"
  cat "$FIX/leaf256.crt" "$FIX/ca384.crt" >"$FIX/chain_p384ca.pem"

  # web server configs
  printf 'http {\n  include servers/*;\n}\n' >"$FIX/nginx.conf"
  mkdir -p "$FIX/servers"
  printf 'server {\n  listen 443 ssl;\n  ssl_certificate /x.crt;\n  ssl_protocols TLSv1.2;\n  ssl_ecdh_curve X25519:secp384r1;\n}\n' >"$FIX/servers/site.conf"
  printf 'server {\n  listen 443 ssl;\n  ssl_certificate /x.crt;\n  ssl_ecdh_curve X25519MLKEM768:X25519;\n}\n' >"$FIX/nginx_pq.conf"
  printf 'Include extra/ssl.conf\n' >"$FIX/httpd.conf"
  mkdir -p "$FIX/extra"
  printf '<VirtualHost *:443>\n  SSLEngine on\n  SSLProtocol -all +TLSv1.2\n</VirtualHost>\n' >"$FIX/extra/ssl.conf"
  printf '<VirtualHost *:443>\n  SSLEngine on\n</VirtualHost>\n' >"$FIX/extra/unused.conf"

  # certbot renewal confs
  mkdir -p "$FIX/renewal"
  printf 'version = 2.11.0\n[renewalparams]\nkey_type = ecdsa\nelliptic_curve = secp256r1\n' >"$FIX/renewal/p256.example.conf"
  printf 'version = 2.11.0\n[renewalparams]\nkey_type = rsa\nrsa_key_size = 3072\n' >"$FIX/renewal/rsa.example.conf"
  printf 'version = 2.11.0\n[renewalparams]\nkey_type = ecdsa\nelliptic_curve = secp384r1\n' >"$FIX/renewal/p384.example.conf"
}

teardown_suite() {
  [[ -n "${FIX:-}" && -d "$FIX" ]] && rm -rf "$FIX"
}

pqy_test_ca() {
  openssl req -x509 -newkey ec -pkeyopt "ec_paramgen_curve:$2" -nodes -days 30 \
    -subj "/CN=Test CA $2" -keyout "$1.key" -out "$1.crt" \
    -addext "basicConstraints=critical,CA:TRUE" >/dev/null 2>&1
}

pqy_test_leaf() {
  openssl req -newkey ec -pkeyopt "ec_paramgen_curve:$2" -nodes -subj "/CN=leaf.$2.test" \
    -keyout "$1.key" -out "$1.csr" >/dev/null 2>&1
  openssl x509 -req -in "$1.csr" -CA "$3.crt" -CAkey "$3.key" -CAcreateserial -days 30 -out "$1.crt" >/dev/null 2>&1
}

# rows are separated by $PQY_FS; flag of the row whose item matches a pattern
flag_of() {
  awk -F"$PQY_FS" -v pat="$1" '$3 ~ pat { print $1; exit }'
}

## ---------- SSH keys ----------

test_key_verdicts() {
  assert_equals amber "$(pqy_ssh_key_verdict 256 ED25519 | cut -d"$PQY_FS" -f1)" "ed25519"
  assert_equals amber "$(pqy_ssh_key_verdict 256 ECDSA | cut -d"$PQY_FS" -f1)" "ecdsa 256"
  assert_equals green "$(pqy_ssh_key_verdict 384 ECDSA | cut -d"$PQY_FS" -f1)" "ecdsa 384"
  assert_equals amber "$(pqy_ssh_key_verdict 2048 RSA | cut -d"$PQY_FS" -f1)" "rsa 2048"
  assert_equals green "$(pqy_ssh_key_verdict 3072 RSA | cut -d"$PQY_FS" -f1)" "rsa 3072"
  assert_equals red "$(pqy_ssh_key_verdict 1024 RSA | cut -d"$PQY_FS" -f1)" "rsa 1024"
  assert_equals red "$(pqy_ssh_key_verdict 1024 DSA | cut -d"$PQY_FS" -f1)" "dsa"
}

test_ssh_keys_from_files() {
  local out
  out=$(audit_ssh_keys "$FIX/ssh_mixed")
  assert_equals amber "$(flag_of 'id_ed25519' <<<"$out")"
  assert_equals green "$(flag_of 'id_ecdsa384' <<<"$out")"
  assert_equals amber "$(flag_of 'id_rsa2048' <<<"$out")"
  assert_equals green "$(flag_of 'id_rsa3072' <<<"$out")"
  assert_equals green "$(flag_of '^key set' <<<"$out")" "mixed set has a fallback key"
}

test_ssh_key_set_only_curves() {
  assert_equals amber "$(audit_ssh_keys "$FIX/ssh_curves" | flag_of '^key set')"
}

test_ssh_kex() {
  assert_equals green "$(audit_ssh_kex $'curve25519-sha256\nmlkem768x25519-sha256' | flag_of '^ssh client')"
  assert_equals red "$(audit_ssh_kex $'curve25519-sha256\necdh-sha2-nistp256' | flag_of '^ssh client')"
}

## ---------- SSH config ----------

test_ssh_config_ssh_rsa() {
  local out
  out=$(audit_ssh_config "$FIX/ssh_config_rsa")
  assert_equals amber "$(flag_of 'Host old' <<<"$out")"
}

test_ssh_config_kex_override() {
  assert_equals red "$(audit_ssh_config "$FIX/ssh_config_kex" | flag_of 'Host classic')"
}

test_ssh_config_ok() {
  local out
  out=$(audit_ssh_config "$FIX/ssh_config_ok")
  assert_equals green "$(cut -d"$PQY_FS" -f1 <<<"$out" | sort -u)" "append-only Kex is fine"
}

test_sshd_default_needs_pq_capable_openssh() {
  printf 'Port 22\nPermitRootLogin no\n' >"$FIX/sshd_config_default"
  mkdir -p "$FIX/nokeys"
  assert_equals green "$(audit_sshd "$FIX/sshd_config_default" "$FIX/nokeys" $'curve25519-sha256\nmlkem768x25519-sha256' | flag_of 'sshd_config_default')"
  assert_equals red "$(audit_sshd "$FIX/sshd_config_default" "$FIX/nokeys" $'curve25519-sha256\necdh-sha2-nistp256' | flag_of 'sshd_config_default')" "OpenSSH 8.x defaults are not PQ"
  printf 'KexAlgorithms curve25519-sha256\n' >"$FIX/sshd_config_classic"
  assert_equals red "$(audit_sshd "$FIX/sshd_config_classic" "$FIX/nokeys" $'mlkem768x25519-sha256' | flag_of 'sshd_config_classic')"
}

## ---------- TLS chains ----------

test_cert_key_types() {
  assert_equals P-256 "$(pqy_cert_key "$FIX/ca256.crt")"
  assert_equals P-384 "$(pqy_cert_key "$FIX/ca384.crt")"
}

test_chain_with_p256_ca_is_red() {
  local out
  out=$(audit_tls_chain "$FIX/chain_p256ca.pem" "test.p256ca")
  assert_equals red "$(flag_of '^CA chain' <<<"$out")"
  assert_equals green "$(flag_of '^leaf' <<<"$out")" "P-384 leaf"
  assert "grep -q 2027-03-15 <<<\"$out\""
}

test_chain_with_p384_ca_and_p256_leaf() {
  local out
  out=$(audit_tls_chain "$FIX/chain_p384ca.pem" "test.p384ca")
  assert_equals green "$(flag_of '^CA chain' <<<"$out")"
  assert_equals amber "$(flag_of '^leaf' <<<"$out")" "P-256 leaf"
}

test_chain_with_s_client_noise() {
  # s_client -showcerts puts subject/issuer lines between the certificates
  local noisy="$FIX/chain_noisy.pem"
  {
    echo "CONNECTED(00000003)"
    echo " 0 s:CN=leaf"
    cat "$FIX/leaf384.crt"
    echo " 1 s:CN=Test CA"
    echo "   i:CN=Test CA"
    cat "$FIX/ca256.crt"
    echo "---"
    echo "Server certificate"
  } >"$noisy"
  local out
  out=$(audit_tls_chain "$noisy" "test.noisy")
  assert_equals red "$(flag_of '^CA chain' <<<"$out")"
  assert "grep -q 'P-384' <<<\"$out\"" "leaf key parsed"
}

test_chain_without_intermediate() {
  assert_equals amber "$(audit_tls_chain "$FIX/leaf384.crt" "test.single" | flag_of '^CA chain')"
}

## ---------- web servers ----------

test_nginx_follows_include_and_flags_curve() {
  local out
  out=$(audit_nginx_conf "$FIX/nginx.conf" "OpenSSL 3.5.1")
  assert_equals amber "$(flag_of '^ssl_ecdh_curve' <<<"$out")"
  assert_equals amber "$(flag_of '^ssl_protocols' <<<"$out")" "no TLSv1.3"
}

test_nginx_pq_curve() {
  assert_equals green "$(audit_nginx_conf "$FIX/nginx_pq.conf" "OpenSSL 3.0.2" | flag_of '^ssl_ecdh_curve')"
}

test_apache_reads_only_included_files() {
  local out
  out=$(audit_apache_conf "$FIX/httpd.conf" "OpenSSL 3.0.13" "$FIX")
  assert_equals amber "$(flag_of '^curves' <<<"$out")" "no curve set, OpenSSL < 3.5"
  assert_equals amber "$(flag_of '^SSLProtocol' <<<"$out")" "no TLSv1.3"
  printf 'ServerName x\n' >"$FIX/httpd_plain.conf"
  assert_equals green "$(audit_apache_conf "$FIX/httpd_plain.conf" "OpenSSL 3.5.0" "$FIX" | cut -d"$PQY_FS" -f1)" "unused.conf is not read"
}

test_openssl_verdicts() {
  assert_equals green "$(pqy_openssl_verdict x "OpenSSL 3.5.0 8 Apr 2025" | cut -d"$PQY_FS" -f1)"
  assert_equals amber "$(pqy_openssl_verdict x "OpenSSL 3.0.13 30 Jan 2024" | cut -d"$PQY_FS" -f1)"
  assert_equals red "$(pqy_openssl_verdict x "OpenSSL 1.1.1w 11 Sep 2023" | cut -d"$PQY_FS" -f1)"
  assert_equals amber "$(pqy_openssl_verdict x "LibreSSL 3.3.6" | cut -d"$PQY_FS" -f1)"
}

test_certbot_lineages() {
  local out
  out=$(audit_certbot "$FIX/renewal")
  assert_equals amber "$(flag_of '^p256.example' <<<"$out")"
  assert_equals green "$(flag_of '^rsa.example' <<<"$out")"
  assert_equals green "$(flag_of '^p384.example' <<<"$out")"
}

## ---------- git ----------

# gpg --list-keys --with-colons samples (fields: 3 bits, 4 algo, 12 capabilities, 17 curve)
GPG_ED25519='pub:u:255:22:AAAA1111:1700000000:::u:::cC:::::ed25519:::0:
sub:u:255:22:BBBB2222:1700000000::::::s:::::ed25519::
sub:u:255:18:CCCC3333:1700000000::::::e:::::cv25519::'
GPG_RSA4096='pub:u:4096:1:DDDD4444:1700000000:::u:::scESC::::::::0:'
GPG_RSA2048='pub:u:2048:1:EEEE5555:1700000000:::u:::scESC::::::::0:'
GPG_P384='pub:u:384:19:FFFF6666:1700000000:::u:::scSC:::::nistp384:::0:'
GPG_DSA='pub:u:1024:17:99997777:1700000000:::u:::scSC::::::::0:'

test_git_object_format() {
  assert_equals amber "$(audit_git sha1 "" openpgp "" "" | flag_of '^object format')"
  assert_equals green "$(audit_git sha256 "" openpgp "" "" | flag_of '^object format')"
  assert_equals "" "$(audit_git "" "" openpgp "" "" | flag_of '^object format')" "no row outside a repo"
}

test_git_version() {
  assert_equals green "$(audit_git "" "git version 2.55.0" openpgp "" "" | flag_of '^git version')"
  assert_equals green "$(audit_git "" "git version 2.39.5 (Apple Git-154)" openpgp "" "" | flag_of '^git version')"
  assert_equals amber "$(audit_git "" "git version 2.25.1" openpgp "" "" | flag_of '^git version')"
}

test_git_ssh_signing_keys() {
  local k="$FIX/ssh_mixed"
  assert_equals amber "$(audit_git "" "" ssh "$k/id_ed25519.pub" "" | flag_of 'signing key [(]ssh ED25519')"
  assert_equals amber "$(audit_git "" "" ssh "$k/id_ecdsa256" "" | flag_of 'signing key [(]ssh ECDSA 256')" "private key path -> .pub"
  assert_equals green "$(audit_git "" "" ssh "$k/id_ecdsa384.pub" "" | flag_of 'signing key [(]ssh ECDSA 384')"
  assert_equals green "$(audit_git "" "" ssh "key::$(cat "$k/id_rsa3072.pub")" "" | flag_of 'signing key [(]ssh RSA 3072')" "literal key::"
  assert_equals amber "$(audit_git "" "" ssh "$k/missing.pub" "" | flag_of '^commit signing')"
  assert_equals amber "$(audit_git "" "" ssh "" "" | flag_of '^commit signing')"
  # same finding wording as the SSH key checks
  local want
  want=$(pqy_ssh_key_verdict 256 ED25519 | cut -d"$PQY_FS" -f2)
  assert_equals "$want" "$(audit_git "" "" ssh "$k/id_ed25519.pub" "" | cut -d"$PQY_FS" -f4)"
}

test_git_gpg_signing_keys() {
  assert_equals amber "$(audit_git "" "" openpgp X "$GPG_ED25519" | flag_of 'openpgp ED25519 256')" "signing subkey is used"
  assert_equals green "$(audit_git "" "" openpgp X "$GPG_RSA4096" | flag_of 'openpgp RSA 4096')"
  assert_equals amber "$(audit_git "" "" openpgp X "$GPG_RSA2048" | flag_of 'openpgp RSA 2048')"
  assert_equals green "$(audit_git "" "" openpgp X "$GPG_P384" | flag_of 'openpgp ECDSA 384')"
  assert_equals red "$(audit_git "" "" openpgp X "$GPG_DSA" | flag_of 'openpgp DSA')"
  assert_equals green "$(audit_git "" "" openpgp "" "" | flag_of '^commit signing$')" "no signing configured"
  assert_equals amber "$(audit_git "" "" x509 X "" | flag_of '^commit signing')"
}

test_git_security_fixes() {
  local v
  for v in 2.56.1 2.57.0 2.55.1 2.54.1 2.53.2 2.52.1 2.51.3 2.50.2; do
    assert_equals green "$(pqy_git_security_verdict "git version $v" | cut -d"$PQY_FS" -f1)" "$v is patched"
  done
  for v in 2.56.0 2.55.0 2.54.0 2.51.2 2.50.1 2.49.9 2.39.5; do
    assert_equals red "$(pqy_git_security_verdict "git version $v" | cut -d"$PQY_FS" -f1)" "$v is not patched"
  done
}

## ---------- sources & report ----------

test_sources_file_local_and_explicit() {
  # no network here: a readable file is used as is, a missing explicit -S path is an error (exit 1)
  assert_equals "../sources.tsv" "$(pqy_sources_file ../sources.tsv)"
  assert_status_code 1 "pqy_sources_file '$FIX/not_there.tsv'"
}

test_every_source_id_used_exists() {
  # every quoted source-id list in pqy.sh ("id1,id2") must resolve in sources.tsv
  local known id
  known=$(cut -f1 ../sources.tsv | tail -n +2)
  for id in $(grep -oE '"[a-z0-9-]+(,[a-z0-9-]+)*"' ../pqy.sh | tr -d '"' | tr ',' '\n' | sort -u); do
    [[ "$id" =~ ^(nsa|cso|valsorda|bitsight|chrome|ctlogs|bleeping|ai|le|openssh|openssl|nist|pq|cisa|gizmodo|git|github)- ]] || continue
    grep -qx "$id" <<<"$known" || fail "source id [$id] used in pqy.sh but missing in sources.tsv"
  done
  # _cite calls with bare ids
  for id in $(grep -oE '_cite [a-z0-9,-]+' ../pqy.sh | cut -d' ' -f2 | tr ',' '\n' | sort -u); do
    grep -qx "$id" <<<"$known" || fail "source id [$id] used in a _cite call but missing in sources.tsv"
  done
}

test_sources_are_dated_and_https() {
  local bad
  bad=$(awk -F'\t' 'NR>1 && ($2 !~ /^[0-9]{4}-[0-9]{2}(-[0-9]{2})?$/ || $2 < "2021" || $3 !~ /^[0-9]{4}-[0-9]{2}-[0-9]{2}$/ || $6 !~ /^https:\/\//) {print $1}' ../sources.tsv)
  assert_equals "" "$bad" "undated or non-https sources"
  local recent
  recent=$(awk -F'\t' 'NR>1 && $2 >= "2025-01"' ../sources.tsv | wc -l | tr -d ' ')
  assert "[ $recent -ge 8 ]" "at least 8 sources from 2025 or later"
}

test_every_row_cites_a_2026_source() {
  # run every offline check against the fixtures and inspect the source column
  local rows recent
  recent=$(awk -F'\t' 'NR>1 && $2 >= "2026" {print $1}' ../sources.tsv)
  rows=$(
    audit_ssh_keys "$FIX/ssh_mixed"
    audit_ssh_keys "$FIX/nokeys_dir_missing"
    audit_ssh_kex $'mlkem768x25519-sha256'
    audit_ssh_kex $'curve25519-sha256'
    audit_ssh_config "$FIX/ssh_config_rsa"
    audit_ssh_config "$FIX/ssh_config_kex"
    audit_ssh_config "$FIX/ssh_config_ok"
    audit_ssh_config "$FIX/does_not_exist"
    audit_sshd "$FIX/sshd_config_default" "$FIX/ssh_mixed" $'curve25519-sha256'
    audit_sshd "$FIX/unreadable_sshd_config" "$FIX/nokeys" $'curve25519-sha256'
    audit_tls_chain "$FIX/chain_p256ca.pem" t1
    audit_tls_chain "$FIX/chain_p384ca.pem" t2
    audit_tls_chain "$FIX/leaf384.crt" t3
    audit_nginx_conf "$FIX/nginx.conf" "OpenSSL 3.0.2"
    audit_nginx_conf "$FIX/nginx_pq.conf" "OpenSSL 3.5.0"
    audit_nginx_conf "$FIX/missing.conf" ""
    audit_apache_conf "$FIX/httpd.conf" "OpenSSL 3.0.2" "$FIX"
    audit_apache_conf "$FIX/httpd_plain.conf" "OpenSSL 3.5.0" "$FIX"
    audit_certbot "$FIX/renewal"
    pqy_openssl_verdict x "OpenSSL 1.1.1w"
    pqy_openssl_verdict x "LibreSSL 3.3.6"
    audit_git sha1 "git version 2.29.0" openpgp "" ""
    audit_git sha256 "git version 2.55.0" ssh "$FIX/ssh_mixed/id_ed25519" ""
    audit_git "" "" ssh "" ""
    audit_git "" "" x509 "ABC" ""
    audit_git "" "" openpgp "ABCDEF" "$GPG_RSA2048"
    audit_git "" "" openpgp "ABCDEF" "$GPG_DSA"
    pqy_row amber s "dsa" "$(pqy_ssh_key_verdict 1024 DSA | cut -d"$PQY_FS" -f2)" "" "$(pqy_ssh_key_verdict 1024 DSA | cut -d"$PQY_FS" -f4)"
  )
  local n=0 flag sec item _finding _fix srcs id ok
  while IFS="$PQY_FS" read -r flag sec item _finding _fix srcs; do
    [[ -z "$flag" ]] && continue
    n=$((n + 1))
    [[ -n "$srcs" ]] || fail "row without source: $sec / $item"
    ok=0
    for id in $(tr ',' '\n' <<<"$srcs"); do
      grep -qx "$id" <<<"$recent" && ok=1
    done
    ((ok)) || fail "row without a 2026 source: $sec / $item [$srcs]"
  done <<<"$rows"
  assert "[ $n -ge 30 ]" "enough rows exercised ($n)"
}

test_report_counts_and_footnotes() {
  local rows="$FIX/rows.tsv" report="$FIX/report.md"
  {
    pqy_row green "S1" "a" "fine" "" "chrome-p256"
    pqy_row amber "S1" "b" "flagged" "do x" "nsa-pp-26-4956,valsorda-nsa"
    pqy_row red "S2" "c | pipe" "broken" "do y" "ctlogs-p256"
  } >"$rows"
  pqy_write_report "$rows" "$report" ../sources.tsv
  assert "grep -q '1 🟢 fine · 1 🟡 flagged / weaker than recommended · 1 🔴' '$report'"
  assert "grep -q '^\[\^ctlogs-p256\]: ctlogs.dev' '$report'"
  assert "grep -q 'c \\\\| pipe' '$report'" "pipes are escaped"
  # every footnote carries a date
  local undated
  undated=$(grep -E '^\[\^[a-z0-9-]+\]:' "$report" | grep -cvE '\([0-9]{4}-[0-9]{2}(-[0-9]{2})?\)')
  assert_equals 0 "$undated"
  # every cited id has a footnote
  local id
  for id in $(grep -oE '\[\^[a-z0-9-]+\] \(' "$report" | tr -d '[]^( ' | sort -u); do
    grep -q "^\[\^$id\]:" "$report" || fail "no footnote for $id"
  done
}
