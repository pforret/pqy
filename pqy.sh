#!/usr/bin/env bash
### FOR LLMs: QUICK REFERENCE
### -------------------------
### ADDING NEW VERBS: In Option:config(), add verb to the choice line (e.g., "action1,action2,newverb")
###                   then add a case block in Script:main(): newverb) do_newverb ;;
###
### BUILT-IN VERBS: check   => show all options/flags/parameters and required programs
###                 env     => generate an example .env file
###                 install => install required programs, symlink the script, set up bash/zsh completion
###                 update  => update the script to the latest version (git pull)
###
### OPTIONS/FLAGS become variables:
###   flag|f|FORCE|...        => $FORCE (0 or 1)
###   option|o|output|...|x   => $output (default "x")
###   param|1|input|...       => $input (required positional arg)
###
### ENV FILES: Automatically loaded in order (later files override earlier):
###   1. <script_folder>/.env
###   2. <script_folder>/.<script_prefix>.env
###   3. <script_folder>/<script_prefix>.env
###   4. ./.env (current dir, if different from script folder)
###   5. ./.<script_prefix>.env
###   6. ./<script_prefix>.env
###
### Os:require "binary" ["package"] - check if binary exists, die if not
###   Os:require "awk"                      => check for awk, suggest: brew install awk
###   Os:require "convert" "imagemagick"    => check for convert, suggest: brew install imagemagick
###   Os:require "prog" "pip install prog"  => check for prog, suggest: pip install prog
###   With -f/--FORCE flag: auto-installs missing binaries instead of dying
###
### IO FUNCTIONS and effect of --QUIET (-Q) and --VERBOSE (-V):
###   IO:print "msg"   : normal output (stdout)     - hidden by -Q
###   IO:debug "msg"   : debug info (stderr)        - only shown with -V
###   IO:success "msg" : success message (stdout)   - hidden by -Q
###   IO:announce "msg": announcement + 1s pause    - hidden by -Q
###   IO:alert "msg"   : warning message (stderr)   - always shown
###   IO:die "msg"     : error message + exit       - always shown
###   IO:progress "msg": overwriting progress line  - hidden by -Q
###   IO:log "msg"     : append to $log_file        - not affected by -Q/-V
###   IO:confirm "?"   : ask y/N question           - skipped (=yes) with -f/--FORCE
###
### STRING FUNCTIONS:
###   Str:trim "  text  "                => "text" (remove leading/trailing whitespace)
###   Str:lower "HELLO"                  => "hello"
###   Str:upper "hello"                  => "HELLO"
###   Str:ascii "café"                   => "cafe" (remove diacritics)
###   Str:slugify "Hello World!"         => "hello-world" (URL-safe)
###   Str:slugify "Hello World!" "_"     => "hello_world" (custom separator)
###   Str:title "hello world"            => "HelloWorld"
###   Str:title "hello world" "_"        => "Hello_World"
###   Str:digest 8 <<< "text"            => "d3b07384" (MD5 hash, first N chars)
### ==============================================================================

### Created by pforret ( pforret ) on 2026-12-06
### Based on https://github.com/pforret/bashew 1.22.1
script_version="0.0.1" # if there is a VERSION.md in this script's folder, that will have priority over this version number
readonly script_author="peter@forret.com"
readonly script_created="2026-12-06"
readonly run_as_root=0 # run_as_root: 0 = don't check anything / 1 = script MUST run as root / -1 = script MAY NOT run as root
readonly script_description="Audit this machine for post-quantum / P-256 risks (SSH, TLS, nginx, apache, certbot, git) and write a cited markdown report"

function Option:config() {
  ### SYNTAX: type|short|long|description[|default][|choices]
  grep <<<"
#commented lines will be filtered
flag|h|help|show usage
flag|Q|QUIET|no output
flag|V|VERBOSE|also show debug messages
flag|f|FORCE|do not ask for confirmation (always yes)
option|L|LOG_DIR|folder for log files |$HOME/log/$script_prefix
option|T|TMP_DIR|folder for temp files|/tmp/$script_prefix
option|o|output|markdown report file (default: pqy-<host>-<yyyymmdd>.md)|
option|d|domains|comma-separated domains to check over TLS (opt-in network)|
option|s|ssh_hosts|comma-separated SSH hosts to probe for negotiated key exchange (opt-in network)|
option|S|sources|tab-separated citation table|$script_install_folder/sources.tsv
choice|1|action|action to perform|audit,ssh,tls,web,openssl,git,check,env,install,update
" -v -e '^#' -e '^\s*$'
}

#####################################################################
## Put your Script:main script here
#####################################################################

function Script:main() {
  IO:log "[$script_basename] $script_version started"

  Os:require "awk"

  case "${action,,}" in # ${action,,} = lowercase $action
  audit)
    #TIP: use «$script_prefix audit» to check everything on this machine and write a markdown report
    #TIP:> $script_prefix audit
    #TIP:> $script_prefix -d example.com,example.org -s myserver audit
    pqy_run ssh openssl web git tls
    ;;

  ssh)
    #TIP: use «$script_prefix ssh» to check only SSH keys, config and key exchange
    #TIP:> $script_prefix -s myserver ssh
    pqy_run ssh
    ;;

  tls)
    #TIP: use «$script_prefix tls» to check the certificate chain and key exchange of domains
    #TIP:> $script_prefix -d example.com tls
    [[ -z "${domains:-}" ]] && IO:die "tls needs at least one domain: $script_prefix -d example.com tls"
    pqy_run tls
    ;;

  web)
    #TIP: use «$script_prefix web» to check nginx, apache and certbot (and the OpenSSL they use)
    #TIP:> $script_prefix web
    pqy_run web
    ;;

  openssl)
    #TIP: use «$script_prefix openssl» to check only the OpenSSL on the PATH (e.g. on a database server)
    #TIP:> $script_prefix openssl
    pqy_run openssl
    ;;

  git)
    #TIP: use «$script_prefix git» to check the git version, the object format of the current repo and the commit signing key
    #TIP:> $script_prefix git
    pqy_run git
    ;;

  check | env)
    ## leave this default action, it will make it easier to test your script
    #TIP: use «$script_prefix check» to check if this script is ready to execute and what values the options/flags are
    #TIP:> $script_prefix check
    #TIP: use «$script_prefix env» to generate an example .env file
    #TIP:> $script_prefix env > .env
    Script:check
    ;;

  update)
    ## leave this default action, it will make it easier to test your script
    #TIP: use «$script_prefix update» to update to the latest version
    #TIP:> $script_prefix update
    Script:git_pull
    ;;

  install)
    ## leave this default action, it will make it easier to install your script
    #TIP: use «$script_prefix install» to install dependencies and set up bash completion
    #TIP:> $script_prefix install
    Script:install
    ;;

  *)
    IO:die "action [$action] not recognized"
    ;;
  esac
  IO:log "[$script_basename] ended after $SECONDS secs"
  #TIP: >>> bash script created with «pforret/bashew»
  #TIP: >>> for bash development, also check out «pforret/setver» and «pforret/progressbar»
}

#####################################################################
## Put your helper scripts here
## Every audit_* function prints finding rows on stdout, fields separated by the ASCII unit
## separator (0x1F, \$PQY_FS) so empty fields survive `read`:
##   flag | section | item | finding | fix | source ids (comma-separated)
## flag is green / amber / red. The report writer turns rows into markdown.
## pqy is read-only: it never changes keys or configs and never calls sudo.
#####################################################################

PQY_CHROME_CUTOFF="2027-03-15"
PQY_FS=$'\x1f'
PQY_SOURCES_URL="https://raw.githubusercontent.com/pforret/pqy/main/sources.tsv"

function pqy_run() {
  local sections=("$@")
  local rows report
  rows=$(Os:tempfile tsv)
  : >"$rows"
  local section
  for section in "${sections[@]}"; do
    case "$section" in
    ssh)
      IO:progress "SSH keys, config and key exchange ..."
      audit_ssh_keys >>"$rows"
      audit_ssh_kex >>"$rows"
      audit_ssh_config >>"$rows"
      audit_sshd >>"$rows"
      local host
      for host in $(pqy_split_list "${ssh_hosts:-}"); do
        IO:progress "SSH probe $host ..."
        audit_ssh_host "$host" >>"$rows"
      done
      ;;
    openssl)
      IO:progress "OpenSSL ..."
      audit_openssl >>"$rows"
      ;;
    web)
      IO:progress "nginx, apache, certbot ..."
      audit_nginx >>"$rows"
      audit_apache >>"$rows"
      audit_certbot >>"$rows"
      ;;
    git)
      IO:progress "git version, object format and signing key ..."
      audit_git >>"$rows"
      ;;
    tls)
      local domain
      for domain in $(pqy_split_list "${domains:-}"); do
        IO:progress "TLS $domain ..."
        audit_tls_domain "$domain" >>"$rows"
      done
      ;;
    esac
  done
  report="${output:-}"
  [[ -z "$report" ]] && report="pqy-$(hostname -s 2>/dev/null || hostname)-$(date +%Y%m%d).md"
  local srcfile
  local rc=0
  srcfile=$(pqy_sources_file "${sources:-$script_install_folder/sources.tsv}") || rc=$?
  ((rc == 2)) && IO:die "sources.tsv not found next to the script and not downloaded: answer y, run with -f to download it, or pass -S <sources.tsv>"
  ((rc != 0)) && IO:die "sources file [${sources:-$script_install_folder/sources.tsv}] not found (download from $PQY_SOURCES_URL failed or was not tried)"
  pqy_write_report "$rows" "$report" "$srcfile"
  local n_green n_amber n_red
  n_green=$(awk -F"$PQY_FS" '$1=="green"' "$rows" | wc -l | tr -d ' ')
  n_amber=$(awk -F"$PQY_FS" '$1=="amber"' "$rows" | wc -l | tr -d ' ')
  n_red=$(awk -F"$PQY_FS" '$1=="red"' "$rows" | wc -l | tr -d ' ')
  IO:success "$n_green 🟢 / $n_amber 🟡 / $n_red 🔴 → $report"
}

function pqy_sources_file() {
  # pqy_sources_file <path> -> print the path of a readable sources.tsv
  # Only the default path (next to the script) falls back to a download, e.g. after «curl ... | bash»,
  # and only after the user says yes (or -f); an explicit -S path that does not exist is an error.
  # The copy is cached for a day in $TMP_DIR. Exit 1 = not found / download failed, 2 = not confirmed.
  local file="$1"
  if [[ -r "$file" ]]; then
    echo "$file"
    return 0
  fi
  [[ "$file" == "$script_install_folder/sources.tsv" ]] || return 1
  local cache="${TMP_DIR:-/tmp/pqy}/sources.tsv"
  if [[ -r "$cache" ]] && [[ -n "$(find "$cache" -mtime -1 2>/dev/null)" ]]; then
    IO:alert "sources.tsv not found next to the script: using the copy downloaded earlier ($cache)"
    echo "$cache"
    return 0
  fi
  # downloading is the one network call nobody named on the command line: ask first (-f = yes).
  # Read the answer from the terminal, because after «curl ... | bash» stdin is the script itself.
  if ((FORCE == 0)); then
    Os:has_tty || return 2
    local answer=""
    read -r -p "sources.tsv (the citations) is not next to the script. Download it from $PQY_SOURCES_URL? [y/N] " -n 1 answer </dev/tty
    echo " " >&2
    [[ "$answer" =~ ^[Yy]$ ]] || return 2
  fi
  mkdir -p "$(dirname "$cache")" 2>/dev/null || return 1
  local tmp="$cache.part"
  if command -v curl >/dev/null 2>&1; then
    curl -fsSL --max-time 20 -o "$tmp" "$PQY_SOURCES_URL" 2>/dev/null || return 1
  elif command -v wget >/dev/null 2>&1; then
    wget -q -T 20 -O "$tmp" "$PQY_SOURCES_URL" 2>/dev/null || return 1
  else
    return 1
  fi
  # accept only a file that looks like our table
  if [[ "$(head -1 "$tmp")" != $'id\tpublished\tchecked\tpublisher\ttitle\turl' ]]; then
    rm -f "$tmp"
    return 1
  fi
  mv "$tmp" "$cache"
  IO:alert "sources.tsv not found next to the script: downloaded it from $PQY_SOURCES_URL"
  echo "$cache"
}

function pqy_split_list() {
  # "a.com, b.com" -> one per line
  awk -v RS='[, ]+' 'NF' <<<"${1:-}"
}

function pqy_row() {
  # flag section item finding fix sources
  pqy_fields "$1" "$2" "$3" "$4" "${5:-}" "${6:-}"
}

function pqy_timeout() {
  # pqy_timeout <seconds> <cmd...>: use timeout/gtimeout when available
  local secs="$1"
  shift
  if command -v timeout >/dev/null 2>&1; then
    timeout "$secs" "$@"
  elif command -v gtimeout >/dev/null 2>&1; then
    gtimeout "$secs" "$@"
  else
    "$@"
  fi
}

function pqy_version_num() {
  # "3.5.1" -> 30501 ; "10.3p1" -> 100300
  awk -F. '{ maj=$1+0; min=$2+0; pat=$3+0; printf "%d\n", maj*10000+min*100+pat }' <<<"${1:-0}"
}

function pqy_days_since() {
  # days between a YYYY-MM-DD date and today
  local then_s now_s
  now_s=$(date +%s)
  if [[ "$(uname -s)" == "Darwin" ]]; then
    then_s=$(date -j -f "%Y-%m-%d %H:%M:%S" "$1 00:00:00" +%s 2>/dev/null) || return 1
  else
    then_s=$(date -d "$1" +%s 2>/dev/null) || return 1
  fi
  echo $(((now_s - then_s) / 86400))
}

## ---------- SSH ----------

function pqy_ssh_key_info() {
  # print "<bits>\t<TYPE>\t<comment>" for a public key file
  ssh-keygen -l -f "$1" 2>/dev/null | head -1 | awk '{
    bits=$1; type=$NF; gsub(/[()]/,"",type);
    comment=""; for(i=3;i<NF;i++){comment=comment (comment?" ":"") $i}
    printf "%s\t%s\t%s\n", bits, type, comment }'
}

function pqy_fields() {
  # join the arguments with $PQY_FS
  local IFS="$PQY_FS"
  echo "$*"
}

function pqy_ssh_key_verdict() {
  # pqy_ssh_key_verdict <bits> <TYPE> -> "flag<FS>finding<FS>fix<FS>sources"
  local bits="$1" type="$2"
  local fix384="also authorize a non-256-bit-curve key on your servers: \`ssh-keygen -t ecdsa -b 384\` (or \`ssh-keygen -t rsa -b 4096\`)"
  local replace="\`ssh-keygen -t rsa -b 4096\`, then remove this key from all \`authorized_keys\`"
  case "$type" in
  ED25519 | ED25519-SK)
    pqy_fields amber "256-bit curve (Ed25519): flagged by the NSA inventory list; no public attack is known" "keep it for now, but $fix384" "nsa-pp-26-4956,valsorda-nsa"
    ;;
  ECDSA | ECDSA-SK)
    if ((bits >= 384)); then
      pqy_fields green "ECDSA P-$bits: one of the two curves the NSA advisory keeps (P-384/P-521); still quantum-vulnerable, deprecated by NIST after 2030" "" "nsa-pp-26-4956,nist-ir-8547"
    else
      pqy_fields amber "ECDSA P-256: flagged by the NSA inventory list, and called likely weaker by cryptographers" "replace when convenient; $fix384" "nsa-pp-26-4956,valsorda-nsa,bitsight-p256"
    fi
    ;;
  RSA)
    if ((bits >= 3072)); then
      pqy_fields green "RSA-$bits: the NSA advisory names RSA-3072 (or P-384) as the base size for roots of trust; still quantum-vulnerable, deprecated by NIST after 2030. Caveat: Cloudflare's CEO said to assume RSA is affected too (unconfirmed, no key size named)" "" "nsa-pp-26-4956,nist-ir-8547,gizmodo-prince"
    elif ((bits >= 2048)); then
      pqy_fields amber "RSA-$bits: the NSA advisory allows 2048 bits only for legacy support; 3072 recommended" "\`ssh-keygen -t rsa -b 4096\`" "nsa-pp-26-4956,nist-ir-8547"
    else
      pqy_fields red "RSA-$bits: too short to be safe" "$replace" "valsorda-nsa"
    fi
    ;;
  DSA)
    pqy_fields red "DSA: support removed in OpenSSH 10.0" "$replace" "openssh-10,nsa-pp-26-4956"
    ;;
  *)
    pqy_fields amber "unknown key type $type" "" "nsa-pp-26-4956"
    ;;
  esac
}

function audit_ssh_keys() {
  local dir="${1:-$HOME/.ssh}"
  local section="SSH client keys"
  local pub info bits type verdict found=0 strong=0
  for pub in "$dir"/*.pub; do
    [[ -f "$pub" ]] || continue
    info=$(pqy_ssh_key_info "$pub")
    [[ -z "$info" ]] && continue
    found=1
    bits=$(cut -f1 <<<"$info")
    type=$(cut -f2 <<<"$info")
    verdict=$(pqy_ssh_key_verdict "$bits" "$type")
    case "$type" in
    ED25519 | ED25519-SK) ;;
    ECDSA | ECDSA-SK) ((bits >= 384)) && strong=1 ;;
    RSA) ((bits >= 3072)) && strong=1 ;;
    esac
    local flag finding fix srcs
    IFS="$PQY_FS" read -r flag finding fix srcs <<<"$verdict"
    pqy_row "$flag" "$section" "$(basename "$pub") ($type $bits)" "$finding" "$fix" "$srcs"
  done
  if ((found == 0)); then
    pqy_row amber "$section" "$dir" "no public keys found" "" "nsa-pp-26-4956"
  elif ((strong == 1)); then
    pqy_row green "$section" "key set" "you have at least one key that is not a 256-bit curve, so you can drop Ed25519/P-256 quickly if needed" "" "valsorda-nsa"
  else
    pqy_row amber "$section" "key set" "all your keys are 256-bit curves; if those turn out to be weak you have no fallback key" "\`ssh-keygen -t ecdsa -b 384 -f ~/.ssh/id_ecdsa384\`, then add it to your servers' \`authorized_keys\`" "nsa-pp-26-4956,valsorda-nsa"
  fi
}

function audit_ssh_kex() {
  local kex_list="${1:-}"
  local section="SSH key exchange"
  local version
  version=$(ssh -V 2>&1 | head -1)
  [[ -z "$kex_list" ]] && kex_list=$(ssh -Q kex 2>/dev/null)
  if grep -q '^mlkem768x25519-sha256$' <<<"$kex_list"; then
    pqy_row green "$section" "ssh client ($version)" "supports mlkem768x25519-sha256, the hybrid post-quantum key exchange (default since OpenSSH 10.0); this protects sessions against record-now-decrypt-later" "" "openssh-10,openssh-pq"
  elif grep -q '^sntrup761x25519-sha512' <<<"$kex_list"; then
    pqy_row green "$section" "ssh client ($version)" "supports sntrup761x25519-sha512, a hybrid post-quantum key exchange" "upgrade to OpenSSH 10+ for \`mlkem768x25519-sha256\`" "openssh-pq"
  else
    pqy_row red "$section" "ssh client ($version)" "no post-quantum key exchange available: recorded sessions could be decrypted later" "upgrade OpenSSH to 10.0 or newer" "openssh-10,openssh-pq"
  fi
  pqy_row amber "$section" "post-quantum SSH keys" "OpenSSH has no post-quantum signature keys yet; only the key exchange is post-quantum, so keep a fallback key (see above). NIST deprecates classical signatures after 2030 and disallows them after 2035" "" "openssh-pq,nist-ir-8547"
}

function audit_ssh_config() {
  local file="${1:-$HOME/.ssh/config}"
  local section="SSH client config"
  if [[ ! -r "$file" ]]; then
    pqy_row green "$section" "$file" "no user ssh config: OpenSSH defaults apply" "" "openssh-10,openssh-pq"
    return 0
  fi
  local out
  out=$(awk '
    function trim(s){ sub(/^[ \t]+/,"",s); sub(/[ \t]+$/,"",s); return s }
    BEGIN{ host="(global)" }
    /^[ \t]*#/ { next }
    {
      line=trim($0); if(line=="") next
      key=tolower(line); sub(/[ \t=].*/,"",key)
      val=line; sub(/^[^ \t=]+[ \t=]+/,"",val)
      if(key=="host" || key=="match"){ host=val; next }
      if(key=="hostkeyalgorithms" || key=="pubkeyacceptedalgorithms" || key=="pubkeyacceptedkeytypes"){
        if(val ~ /(^|[ ,+])ssh-rsa([ ,]|$)/) printf "rsa\t%s\t%s\n", host, line
      }
      if(key=="kexalgorithms"){
        first=substr(val,1,1)
        if(first=="-"){ if(val ~ /mlkem|sntrup/) printf "kexdrop\t%s\t%s\n", host, line }
        else if(first!="+" && first!="^"){ if(val !~ /mlkem|sntrup/) printf "kexdrop\t%s\t%s\n", host, line }
      }
      if(key=="include") printf "include\t%s\t%s\n", host, line
    }' "$file")
  local kind host line issues=0
  while IFS=$'\t' read -r kind host line; do
    [[ -z "$kind" ]] && continue
    case "$kind" in
    rsa)
      issues=1
      pqy_row amber "$section" "Host $host" "\`$line\` re-enables RSA/SHA-1 signatures (disabled by default since OpenSSH 8.8); not post-quantum related, but a weaker setting" "remove it once the server supports rsa-sha2-256/512 or an Ed25519/ECDSA key" "openssh-88,nsa-pp-26-4956"
      ;;
    kexdrop)
      issues=1
      pqy_row red "$section" "Host $host" "\`$line\` removes the post-quantum key exchange for this host" "drop this \`KexAlgorithms\` line, or put \`mlkem768x25519-sha256\` first" "openssh-10,openssh-pq"
      ;;
    include)
      pqy_row amber "$section" "Host $host" "\`$line\`: included files are not checked by pqy" "" "openssh-pq"
      ;;
    esac
  done <<<"$out"
  ((issues == 0)) && pqy_row green "$section" "$file" "no overrides that weaken key exchange or signatures" "" "openssh-10,openssh-pq"
  return 0
}

function audit_sshd() {
  local config="${1:-/etc/ssh/sshd_config}"
  local keydir="${2:-/etc/ssh}"
  local kex_list="${3:-}"
  # sshd and ssh come from the same OpenSSH install: its kex list tells what the defaults can offer
  [[ -z "$kex_list" ]] && kex_list=$(ssh -Q kex 2>/dev/null)
  local section="SSH server"
  if ! command -v sshd >/dev/null 2>&1 && [[ ! -x /usr/sbin/sshd ]] && [[ ! -f "$config" ]]; then
    return 0
  fi
  if [[ -r "$config" ]]; then
    local kexline
    kexline=$(grep -iE '^[[:space:]]*KexAlgorithms[[:space:]]' "$config" | head -1 | awk '{$1=$1};1')
    if [[ -z "$kexline" ]] && grep -qE '^(mlkem768x25519-sha256|sntrup761x25519-sha512)' <<<"$kex_list"; then
      pqy_row green "$section" "$config" "no KexAlgorithms override and this OpenSSH supports a post-quantum hybrid, so the defaults use it (included files are not checked; run \`sudo sshd -T | grep kex\` to confirm)" "" "openssh-10,openssh-pq"
    elif [[ -z "$kexline" ]]; then
      pqy_row red "$section" "$config" "no KexAlgorithms override, but this OpenSSH has no post-quantum key exchange: sessions to this server are not post-quantum" "upgrade OpenSSH to 10.0+ (9.0+ for sntrup761x25519)" "openssh-10,openssh-pq"
    else
      local val="${kexline#* }"
      if [[ "$val" =~ ^[+^] ]] || { [[ ! "$val" =~ ^- ]] && [[ "$val" =~ mlkem|sntrup ]]; }; then
        pqy_row green "$section" "$config" "\`$kexline\` keeps a post-quantum key exchange" "" "openssh-10,openssh-pq"
      else
        pqy_row red "$section" "$config" "\`$kexline\` removes the post-quantum key exchange" "add \`mlkem768x25519-sha256\` (OpenSSH 9.9+) or \`sntrup761x25519-sha512\` to \`KexAlgorithms\`" "openssh-10,openssh-pq"
      fi
    fi
  else
    pqy_row amber "$section" "$config" "not readable without root: run with sudo for details" "\`sudo sshd -T | grep -E '^(kexalgorithms|hostkey)'\`" "nsa-pp-26-4956,openssh-pq"
  fi
  local pub info bits type verdict flag finding fix srcs
  for pub in "$keydir"/ssh_host_*_key.pub; do
    [[ -f "$pub" ]] || continue
    info=$(pqy_ssh_key_info "$pub")
    [[ -z "$info" ]] && continue
    bits=$(cut -f1 <<<"$info")
    type=$(cut -f2 <<<"$info")
    verdict=$(pqy_ssh_key_verdict "$bits" "$type")
    IFS="$PQY_FS" read -r flag finding fix srcs <<<"$verdict"
    [[ "$flag" == "amber" ]] && fix="keep it, and make sure an RSA-3072+ or ECDSA P-384 host key is also offered (\`ssh-keygen -A\` creates the defaults)"
    pqy_row "$flag" "$section" "host key $(basename "$pub") ($type $bits)" "$finding" "$fix" "$srcs"
  done
  return 0
}

function audit_ssh_host() {
  local host="$1"
  local section="SSH remote hosts"
  local out kex hostkey
  out=$(pqy_timeout 15 ssh -v -o BatchMode=yes -o ConnectTimeout=5 \
    -o PreferredAuthentications=none -o PubkeyAuthentication=no -o PasswordAuthentication=no \
    -o KbdInteractiveAuthentication=no -o GSSAPIAuthentication=no \
    -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null "$host" exit 2>&1)
  kex=$(grep -oE 'kex: algorithm: [^ ]+' <<<"$out" | head -1 | awk '{print $3}')
  hostkey=$(grep -oE 'Server host key: [^ ]+' <<<"$out" | head -1 | awk '{print $4}')
  if [[ -z "$kex" ]]; then
    pqy_row amber "$section" "$host" "could not negotiate (unreachable or refused), so its key exchange is unknown" "" "openssh-pq"
    return 0
  fi
  if [[ "$kex" =~ mlkem|sntrup ]]; then
    pqy_row green "$section" "$host" "negotiated $kex (post-quantum hybrid); host key $hostkey" "" "openssh-10,openssh-pq"
  else
    pqy_row red "$section" "$host" "negotiated $kex: not post-quantum, so recorded sessions could be decrypted later; host key $hostkey" "upgrade OpenSSH on $host to 10.0+ (or 9.0+ for sntrup761x25519)" "openssh-10,openssh-pq"
  fi
}

## ---------- OpenSSL / web servers ----------

function pqy_openssl_verdict() {
  # pqy_openssl_verdict "<label>" "<openssl version string>" -> row
  local label="$1" vstring="$2"
  local section="OpenSSL"
  local num
  if [[ "$vstring" =~ LibreSSL ]]; then
    pqy_row amber "$section" "$label" "$vstring: LibreSSL; ML-KEM support not verified by pqy" "for servers, build against OpenSSL 3.5+" "openssl-35,chrome-p256"
    return 0
  fi
  local ver
  ver=$(awk '{print $2}' <<<"$vstring")
  num=$(pqy_version_num "$ver")
  if ((num >= 30500)); then
    pqy_row green "$section" "$label" "$vstring: 3.5+ offers the hybrid post-quantum group X25519MLKEM768 by default" "" "openssl-35,chrome-p256"
  elif ((num >= 30000)); then
    pqy_row amber "$section" "$label" "$vstring: no ML-KEM; TLS key exchange is not post-quantum" "upgrade to OpenSSL 3.5+ (or a distro release that ships it)" "openssl-35,chrome-p256"
  else
    pqy_row red "$section" "$label" "$vstring: end-of-life and no ML-KEM" "upgrade to OpenSSL 3.5+" "openssl-35,chrome-p256"
  fi
}

function audit_openssl() {
  command -v openssl >/dev/null 2>&1 || return 0
  pqy_openssl_verdict "openssl on PATH ($(command -v openssl))" "$(openssl version 2>/dev/null)"
}

function pqy_openssl_has_mlkem() {
  # 0 if the version string is OpenSSL >= 3.5
  [[ "$1" =~ LibreSSL ]] && return 1
  local num
  num=$(pqy_version_num "$(awk '{print $2}' <<<"$1")")
  ((num >= 30500))
}

function pqy_conf_text() {
  # pqy_conf_text <main conf file> <server root>: the main file plus the files its uncommented
  # include / Include / IncludeOptional lines pull in (two levels), without reading unused files
  local main="$1" root="${2:-$(dirname "$1")}" level="${3:-0}"
  [[ -r "$main" ]] || return 0
  cat "$main"
  ((level >= 2)) && return 0
  local pattern file
  while IFS= read -r pattern; do
    [[ "$pattern" == /* ]] || pattern="$root/$pattern"
    # shellcheck disable=SC2086
    for file in $(IFS=' '; compgen -G "$pattern" 2>/dev/null); do
      [[ -f "$file" ]] && pqy_conf_text "$file" "$root" $((level + 1))
    done
  done < <(awk 'tolower($1)=="include" || tolower($1)=="includeoptional" { p=$2; gsub(/[;"]/,"",p); print p }' "$main")
}

function audit_nginx_conf() {
  # audit_nginx_conf <main conf file> "<openssl version string>"
  local conf="$1" ossl="${2:-}"
  local section="nginx"
  local text
  text=$(pqy_conf_text "$conf" "$(dirname "$conf")")
  if [[ -z "$text" ]]; then
    pqy_row amber "$section" "$conf" "config not readable: run with sudo for details" "\`sudo nginx -T | grep -E 'ssl_(ecdh_curve|protocols)'\`" "chrome-p256"
    return 0
  fi
  if ! grep -qE '^[^#]*ssl_certificate[[:space:]]' <<<"$text"; then
    pqy_row green "$section" "$conf" "no TLS server blocks found, so there is nothing to check for the Chrome cutoff or the key exchange" "" "chrome-p256"
    return 0
  fi
  local curve protos
  curve=$(grep -E '^[^#]*ssl_ecdh_curve[[:space:]]' <<<"$text" | head -1 | awk '{$1=$1};1')
  protos=$(grep -E '^[^#]*ssl_protocols[[:space:]]' <<<"$text" | head -1 | awk '{$1=$1};1')
  if [[ -n "$curve" ]]; then
    if [[ "$curve" =~ X25519MLKEM768 ]]; then
      pqy_row green "$section" "ssl_ecdh_curve" "\`$curve\` offers the hybrid post-quantum group" "" "openssl-35,chrome-p256"
    else
      pqy_row amber "$section" "ssl_ecdh_curve" "\`$curve\` has no post-quantum group" "\`ssl_ecdh_curve X25519MLKEM768:X25519:secp384r1;\` (needs OpenSSL 3.5+)" "openssl-35,chrome-p256"
    fi
  elif pqy_openssl_has_mlkem "$ossl"; then
    pqy_row green "$section" "ssl_ecdh_curve" "not set: the OpenSSL defaults ($ossl) offer X25519MLKEM768" "" "openssl-35,chrome-p256"
  else
    pqy_row amber "$section" "ssl_ecdh_curve" "not set, and nginx is built with ${ossl:-an unknown OpenSSL}: no post-quantum key exchange" "rebuild/upgrade nginx against OpenSSL 3.5+, then \`ssl_ecdh_curve X25519MLKEM768:X25519:secp384r1;\`" "openssl-35,chrome-p256"
  fi
  if [[ -n "$protos" ]] && [[ ! "$protos" =~ TLSv1\.3 ]]; then
    pqy_row amber "$section" "ssl_protocols" "\`$protos\` lacks TLSv1.3, which post-quantum key exchange needs" "\`ssl_protocols TLSv1.2 TLSv1.3;\`" "openssl-35,chrome-p256"
  fi
  return 0
}

function audit_nginx() {
  command -v nginx >/dev/null 2>&1 || return 0
  local info ossl conf
  info=$(nginx -V 2>&1)
  ossl=$(grep -oE '(built|running) with (OpenSSL|LibreSSL|BoringSSL) [^ ]+' <<<"$info" | tail -1 | sed -E 's/^(built|running) with //')
  [[ -n "$ossl" ]] && pqy_openssl_verdict "nginx is built with" "$ossl"
  conf=$(grep -oE -- '--conf-path=[^ ]+' <<<"$info" | cut -d= -f2)
  [[ -z "$conf" ]] && conf="/etc/nginx/nginx.conf"
  audit_nginx_conf "$conf" "$ossl"
}

function audit_apache_conf() {
  # audit_apache_conf <main conf file> "<openssl version string>" [server root]
  local conf="$1" ossl="${2:-}" root="${3:-$(dirname "$1")}"
  local section="apache"
  local text
  text=$(pqy_conf_text "$conf" "$root")
  if [[ -z "$text" ]]; then
    pqy_row amber "$section" "$conf" "config not readable: run with sudo for details" "" "chrome-p256"
    return 0
  fi
  if ! grep -qiE '^[^#]*SSLEngine[[:space:]]+on' <<<"$text"; then
    pqy_row green "$section" "$conf" "no TLS virtual hosts found (SSLEngine on), so there is nothing to check for the Chrome cutoff or the key exchange" "" "chrome-p256"
    return 0
  fi
  local curve protos
  curve=$(grep -iE '^[^#]*SSLOpenSSLConfCmd[[:space:]]+(Curves|Groups)[[:space:]]' <<<"$text" | head -1 | awk '{$1=$1};1')
  protos=$(grep -iE '^[^#]*SSLProtocol[[:space:]]' <<<"$text" | head -1 | awk '{$1=$1};1')
  if [[ -n "$curve" ]]; then
    if [[ "$curve" =~ X25519MLKEM768 ]]; then
      pqy_row green "$section" "SSLOpenSSLConfCmd Curves" "\`$curve\` offers the hybrid post-quantum group" "" "openssl-35,chrome-p256"
    else
      pqy_row amber "$section" "SSLOpenSSLConfCmd Curves" "\`$curve\` has no post-quantum group" "\`SSLOpenSSLConfCmd Curves X25519MLKEM768:X25519:secp384r1\` (needs OpenSSL 3.5+)" "openssl-35,chrome-p256"
    fi
  elif pqy_openssl_has_mlkem "$ossl"; then
    pqy_row green "$section" "curves" "not set: the OpenSSL defaults ($ossl, assumed to be the one mod_ssl uses) offer X25519MLKEM768" "" "openssl-35,chrome-p256"
  else
    pqy_row amber "$section" "curves" "not set, and OpenSSL is ${ossl:-unknown}: no post-quantum key exchange" "upgrade to OpenSSL 3.5+, then \`SSLOpenSSLConfCmd Curves X25519MLKEM768:X25519:secp384r1\`" "openssl-35,chrome-p256"
  fi
  # TLSv1.3 is enabled by "TLSv1.3", "+TLSv1.3", "all" or "+all" ("-all" disables everything)
  local has13=0
  [[ "$protos" =~ (^|[[:space:]+])(TLSv1\.3|all)([[:space:]]|$) ]] && has13=1
  [[ "$protos" =~ -TLSv1\.3 ]] && has13=0
  if [[ -n "$protos" ]] && ((has13 == 0)); then
    pqy_row amber "$section" "SSLProtocol" "\`$protos\` lacks TLSv1.3, which post-quantum key exchange needs" "\`SSLProtocol -all +TLSv1.2 +TLSv1.3\`" "openssl-35,chrome-p256"
  fi
  return 0
}

function audit_apache() {
  local ctl=""
  command -v apachectl >/dev/null 2>&1 && ctl=apachectl
  [[ -z "$ctl" ]] && command -v apache2ctl >/dev/null 2>&1 && ctl=apache2ctl
  [[ -z "$ctl" ]] && return 0
  local info root file conf
  info=$("$ctl" -V 2>/dev/null)
  root=$(grep -oE 'HTTPD_ROOT="[^"]+"' <<<"$info" | cut -d'"' -f2)
  file=$(grep -oE 'SERVER_CONFIG_FILE="[^"]+"' <<<"$info" | cut -d'"' -f2)
  if [[ "$file" == /* ]]; then conf="$file"; else conf="$root/$file"; fi
  [[ -z "$file" ]] && conf="/etc/apache2/apache2.conf" && root="/etc/apache2"
  # mod_ssl is linked against the OpenSSL that ships next to apachectl (/usr/sbin -> /usr/bin)
  local ctlpath ossl_bin
  ctlpath=$(command -v "$ctl")
  ossl_bin="$(dirname "$ctlpath")/openssl"
  [[ -x "$ossl_bin" ]] || ossl_bin="$(dirname "$(dirname "$ctlpath")")/bin/openssl"
  [[ -x "$ossl_bin" ]] || ossl_bin="openssl"
  local ossl
  ossl=$("$ossl_bin" version 2>/dev/null)
  [[ -n "$ossl" ]] && pqy_openssl_verdict "apache: $ossl_bin (assumed mod_ssl library)" "$ossl"
  audit_apache_conf "$conf" "$ossl" "$root"
}

function audit_certbot() {
  local dir="${1:-/etc/letsencrypt/renewal}"
  local section="Let's Encrypt / certbot"
  if [[ ! -d "$dir" ]]; then
    command -v certbot >/dev/null 2>&1 || return 0
    pqy_row amber "$section" "$dir" "certbot is installed but $dir does not exist (or needs root)" "\`sudo ls $dir\`" "chrome-p256"
    return 0
  fi
  if [[ ! -r "$dir" ]]; then
    pqy_row amber "$section" "$dir" "not readable without root: run with sudo for details" "\`sudo grep -H -E 'key_type|elliptic_curve' $dir/*.conf\`" "chrome-p256"
    return 0
  fi
  pqy_row green "$section" "Let's Encrypt chain" "Let's Encrypt issues from RSA and ECDSA P-384 intermediates under RSA (X1) and P-384 (X2) roots, so Chrome's P-256 CA cutoff does not affect it" "" "le-chains,chrome-p256"
  local conf name ktype curve size
  for conf in "$dir"/*.conf; do
    [[ -f "$conf" ]] || continue
    name=$(basename "$conf" .conf)
    ktype=$(awk -F'[ =]+' '$1=="key_type"{print $2}' "$conf")
    curve=$(awk -F'[ =]+' '$1=="elliptic_curve"{print $2}' "$conf")
    size=$(awk -F'[ =]+' '$1=="rsa_key_size"{print $2}' "$conf")
    if [[ "$ktype" == "rsa" ]]; then
      if [[ -n "$size" ]] && ((size < 2048)); then
        pqy_row red "$section" "$name" "RSA-$size leaf key: too short" "\`certbot renew --cert-name $name --key-type rsa --rsa-key-size 3072 --force-renewal\`" "valsorda-nsa"
      else
        pqy_row green "$section" "$name" "RSA-${size:-2048} leaf key: not named in the advisory. Caveat: Cloudflare's CEO said to assume RSA is affected too (unconfirmed, no key size named)" "" "valsorda-nsa,chrome-p256,gizmodo-prince"
      fi
    elif [[ "$curve" == "secp384r1" || "$curve" == "secp521r1" ]]; then
      pqy_row green "$section" "$name" "ECDSA $curve leaf key: kept by the NSA list" "" "nsa-pp-26-4956,chrome-p256"
    else
      pqy_row amber "$section" "$name" "ECDSA ${curve:-secp256r1 (default)} leaf key: P-256 is flagged; Google also recommends moving server keys off P-256 (the leaf is not what Chrome blocks)" "\`certbot renew --cert-name $name --key-type ecdsa --elliptic-curve secp384r1 --force-renewal\`" "chrome-p256,nsa-pp-26-4956"
    fi
  done
  return 0
}

## ---------- TLS domains ----------

function pqy_cert_key() {
  # print the key of a PEM certificate: P-256 / P-384 / P-521 / RSA-<bits> / Ed25519 / other
  local text
  text=$(openssl x509 -noout -text -in "$1" 2>/dev/null)
  if grep -qE 'NIST CURVE: P-256|ASN1 OID: prime256v1' <<<"$text"; then
    echo "P-256"
  elif grep -qE 'NIST CURVE: P-384|ASN1 OID: secp384r1' <<<"$text"; then
    echo "P-384"
  elif grep -qE 'NIST CURVE: P-521|ASN1 OID: secp521r1' <<<"$text"; then
    echo "P-521"
  elif grep -q 'rsaEncryption' <<<"$text"; then
    echo "RSA-$(grep -oE 'Public-Key: \(([0-9]+) bit\)' <<<"$text" | head -1 | grep -oE '[0-9]+')"
  elif grep -qi 'ED25519' <<<"$text"; then
    echo "Ed25519"
  else
    echo "other"
  fi
}

function pqy_cert_cn() {
  openssl x509 -noout -subject -in "$1" 2>/dev/null | sed -E 's/.*CN ?= ?//; s/,.*//'
}

function pqy_cert_enddate() {
  # YYYY-MM-DD of notAfter
  local raw
  raw=$(openssl x509 -noout -enddate -in "$1" 2>/dev/null | cut -d= -f2)
  if [[ "$(uname -s)" == "Darwin" ]]; then
    date -j -f "%b %e %T %Y %Z" "$raw" +%Y-%m-%d 2>/dev/null || echo "$raw"
  else
    date -d "$raw" +%Y-%m-%d 2>/dev/null || echo "$raw"
  fi
}

function audit_tls_chain() {
  # audit_tls_chain <file with concatenated PEM certs, leaf first> <label>
  local chain="$1" label="$2"
  local section="TLS $label"
  local splitdir
  splitdir=$(Os:tempfile d)
  mkdir -p "$splitdir"
  # only copy lines inside BEGIN/END: s_client puts text between certificates, and
  # printing to a closed file in awk would reopen (and truncate) it
  awk -v dir="$splitdir" '/-----BEGIN CERTIFICATE-----/{n++; f=sprintf("%s/%02d.pem",dir,n); inside=1}
    inside{print > f} /-----END CERTIFICATE-----/{inside=0; close(f)}' "$chain"
  local certs=("$splitdir"/*.pem)
  if [[ ! -f "${certs[0]}" ]]; then
    pqy_row amber "$section" "certificate chain" "no certificates received" "" "chrome-p256"
    rm -rf "$splitdir"
    return 0
  fi
  local leaf="${certs[0]}" leafkey leafend
  leafkey=$(pqy_cert_key "$leaf")
  leafend=$(pqy_cert_enddate "$leaf")
  if [[ "$leafkey" == "P-256" ]]; then
    pqy_row amber "$section" "leaf $(pqy_cert_cn "$leaf") ($leafkey, expires $leafend)" "P-256 server key: not blocked by Chrome (only CA keys are), but Google recommends moving server keys off P-256" "reissue with a P-384 or RSA key (certbot: \`--key-type ecdsa --elliptic-curve secp384r1\`)" "chrome-p256,nsa-pp-26-4956"
  else
    pqy_row green "$section" "leaf $(pqy_cert_cn "$leaf") ($leafkey, expires $leafend)" "server key is not a 256-bit curve" "" "chrome-p256"
  fi
  local i ca key bad="" cas=""
  for ((i = 1; i < ${#certs[@]}; i++)); do
    ca="${certs[$i]}"
    key=$(pqy_cert_key "$ca")
    cas="$cas${cas:+, }$(pqy_cert_cn "$ca") ($key)"
    [[ "$key" == "P-256" ]] && bad="$bad${bad:+, }$(pqy_cert_cn "$ca")"
  done
  if ((${#certs[@]} < 2)); then
    pqy_row amber "$section" "CA chain" "the server sends no intermediate certificates, so pqy cannot check the CA keys" "serve the full chain (\`fullchain.pem\`)" "chrome-p256"
  elif [[ -n "$bad" ]]; then
    local when="Chrome will reject this site from $PQY_CHROME_CUTOFF"
    [[ "$leafend" > "$PQY_CHROME_CUTOFF" ]] && when="$when, and this certificate is still valid then ($leafend)"
    pqy_row red "$section" "CA chain: $cas" "P-256 CA key in the chain ($bad): $when" "get a certificate from a CA whose chain has no P-256 keys (e.g. Let's Encrypt, or your CA's RSA/P-384 hierarchy) and install it before $PQY_CHROME_CUTOFF" "chrome-p256,ctlogs-p256,bleeping-p256"
  else
    pqy_row green "$section" "CA chain: $cas" "no P-256 CA keys in the served chain (the root is usually not served)" "" "chrome-p256"
  fi
  rm -rf "$splitdir"
}

function audit_tls_domain() {
  local domain="$1"
  local host="${domain%%:*}" port="443"
  [[ "$domain" == *:* ]] && port="${domain##*:}"
  local section="TLS $domain"
  local chain out
  chain=$(Os:tempfile pem)
  pqy_timeout 15 openssl s_client -connect "$host:$port" -servername "$host" -showcerts </dev/null 2>/dev/null >"$chain"
  if ! grep -q 'BEGIN CERTIFICATE' "$chain"; then
    pqy_row amber "$section" "connection" "could not connect to $host:$port, so its chain is unknown before the Chrome cutoff" "" "chrome-p256"
    return 0
  fi
  audit_tls_chain "$chain" "$domain"
  out=$(pqy_timeout 15 openssl s_client -connect "$host:$port" -servername "$host" -groups X25519MLKEM768 -brief </dev/null 2>&1)
  if grep -qiE 'unknown group|failed.*groups|SSL_CONF_cmd|unknown option' <<<"$out"; then
    pqy_row amber "$section" "key exchange" "cannot probe: the local openssl ($(openssl version)) does not support X25519MLKEM768" "run \`pqy\` with OpenSSL 3.5+ on the PATH" "openssl-35,chrome-p256"
  elif grep -qE 'X25519MLKEM768' <<<"$out"; then
    pqy_row green "$section" "key exchange" "server negotiates X25519MLKEM768 (hybrid post-quantum)" "" "openssl-35,chrome-p256"
  else
    pqy_row amber "$section" "key exchange" "server does not accept X25519MLKEM768: TLS sessions are not post-quantum" "upgrade the server to OpenSSL 3.5+ and enable X25519MLKEM768 (see nginx/apache rows)" "openssl-35,chrome-p256"
  fi
}

## ---------- git ----------

function pqy_git_objfmt_verdict() {
  # pqy_git_objfmt_verdict <sha1|sha256|...> <repo label> -> row
  local fmt="$1" label="$2"
  local section="Git"
  case "$fmt" in
  sha256)
    pqy_row green "$section" "object format of $label" "SHA-256 objects: the successor hash Git picked; Grover's algorithm leaves SHA-256 with about 128-bit strength" "" "git-hash-transition,github-sha256"
    ;;
  sha1)
    pqy_row amber "$section" "object format of $label" "SHA-1 objects: a classical weakness, not a quantum one. SHA-1 collisions have been practical since SHAttered (2017), so Git uses hardened SHA-1 (collision detection) since 2.13. The hash of an existing repo cannot be changed, and Git 3.0 will make SHA-256 the default for new repos" "for new repos: \`git init --object-format=sha256\` (on GitHub: pick SHA-256 at creation, public preview since 2026-12-03), if your host and tools support it" "git-hash-transition,git-breaking,github-sha256"
    ;;
  *)
    pqy_row amber "$section" "object format of $label" "unknown object format [$fmt]" "" "git-hash-transition,github-sha256"
    ;;
  esac
}

function pqy_git_version_verdict() {
  # pqy_git_version_verdict "git version 2.55.0" -> row
  local vstring="$1"
  local section="Git"
  local ver num
  ver=$(awk '{print $3}' <<<"$vstring")
  num=$(pqy_version_num "$ver")
  if ((num >= 23000)); then
    pqy_row green "$section" "$vstring" "Git 2.30 or later: can create and use SHA-256 repositories (the version GitHub requires for them)" "" "github-sha256,git-breaking"
  else
    pqy_row amber "$section" "$vstring" "older than Git 2.30: cannot work with SHA-256 repositories, which GitHub now offers and Git 3.0 will make the default" "upgrade Git to 2.30 or later" "github-sha256,git-breaking"
  fi
}

function pqy_git_patched() {
  # pqy_git_patched <x.y.z> -> exit 0 when this upstream version has the 2026-11-10 security fixes
  # fixed in 2.56.1, backported to 2.55.1, 2.54.1, 2.53.1, 2.52.1, 2.51.3, 2.50.2
  local num minor
  num=$(pqy_version_num "$1")
  minor=$((num / 100))
  ((num >= 25601)) && return 0
  case "$minor" in
  255) ((num >= 25501)) ;;
  254) ((num >= 25401)) ;;
  253) ((num >= 25301)) ;;
  252) ((num >= 25201)) ;;
  251) ((num >= 25103)) ;;
  250) ((num >= 25002)) ;;
  256) ((num >= 25601)) ;;
  *) ((num > 25600)) ;;
  esac
}

function pqy_git_security_verdict() {
  # pqy_git_security_verdict "git version 2.55.0" -> row (not post-quantum: a known-CVE check on the same binary)
  local vstring="$1"
  local section="Git"
  local ver
  ver=$(awk '{print $3}' <<<"$vstring")
  if pqy_git_patched "$ver"; then
    pqy_row green "$section" "security fixes ($ver)" "has the fixes for the six CVEs of 2026-11-10 (code execution on clone, path traversal, signature-stripping stack corruption, ...)" "" "github-git-cve-2611"
  else
    pqy_row red "$section" "security fixes ($ver)" "missing the fixes for the six CVEs of 2026-11-10, including code execution when cloning a malicious repository (not post-quantum related). Distro and Apple builds may carry the fix under an older version number: check your vendor's advisory" "upgrade to Git 2.56.1 (or 2.55.1, 2.54.1, 2.53.1, 2.52.1, 2.51.3, 2.50.2); until then clone and merge only from trusted sources" "github-git-cve-2611"
  fi
}

function pqy_gpg_key_info() {
  # pqy_gpg_key_info <gpg --with-colons output> -> "<bits>\t<TYPE>" of the first signing-capable (sub)key
  awk -F: '($1=="pub" || $1=="sub") && $12 ~ /s/ {
    algo=$4; bits=$3; curve=tolower($17); type="UNKNOWN(" algo (curve?"/" curve:"") ")"
    if(algo==1 || algo==3) type="RSA"
    else if(algo==17) type="DSA"
    else if(algo==22 && curve ~ /ed25519/) { type="ED25519"; bits=256 }
    else if(algo==22 && curve ~ /ed448/) { type="ED448"; bits=448 }
    else if(algo==19 && curve=="nistp256") { type="ECDSA"; bits=256 }
    else if(algo==19 && curve=="nistp384") { type="ECDSA"; bits=384 }
    else if(algo==19 && curve=="nistp521") { type="ECDSA"; bits=521 }
    printf "%s\t%s\n", bits, type; exit }' <<<"${1:-}"
}

function pqy_git_signing_rows() {
  # pqy_git_signing_rows <gpg.format> <user.signingkey> <gpg --with-colons output, for openpgp>
  local format="${1:-openpgp}" key="$2" colons="$3"
  local section="Git"
  local fix384="consider signing with a key that is not a 256-bit curve: \`ssh-keygen -t ecdsa -b 384 -f ~/.ssh/id_git_signing\`, then \`git config --global user.signingkey ~/.ssh/id_git_signing.pub\`; signatures stay in the history for years, which is what forge-later attacks target"
  local info="" bits type verdict flag finding fix srcs
  case "$format" in
  ssh)
    if [[ -z "$key" ]]; then
      pqy_row amber "$section" "commit signing (ssh)" "\`gpg.format=ssh\` without \`user.signingkey\`: git uses \`gpg.ssh.defaultKeyCommand\` (e.g. the first key of \`ssh-add -L\`), so pqy cannot tell which key signs" "\`git config --global user.signingkey ~/.ssh/<key>.pub\`" "nsa-pp-26-4956,git-234"
      return 0
    fi
    if [[ "$key" == key::* ]]; then
      info=$(pqy_ssh_key_info <(printf '%s\n' "${key#key::}"))
    else
      key="${key/#\~/$HOME}"
      [[ "$key" != *.pub && -f "$key.pub" ]] && key="$key.pub"
      [[ -f "$key" ]] && info=$(pqy_ssh_key_info "$key")
    fi
    ;;
  openpgp)
    [[ -z "$key" && -z "$colons" ]] && {
      pqy_row green "$section" "commit signing" "no \`user.signingkey\` configured: no commit or tag signatures for pqy to check" "" "nsa-pp-26-4956"
      return 0
    }
    info=$(pqy_gpg_key_info "$colons")
    ;;
  *)
    pqy_row amber "$section" "commit signing ($format)" "\`gpg.format=$format\` (X.509 / gpgsm): the signing key is not checked by pqy" "" "nsa-pp-26-4956"
    return 0
    ;;
  esac
  if [[ -z "$info" ]]; then
    pqy_row amber "$section" "commit signing ($format)" "signing key [$key] not found, so its algorithm is unknown" "" "nsa-pp-26-4956"
    return 0
  fi
  bits=$(cut -f1 <<<"$info")
  type=$(cut -f2 <<<"$info")
  if [[ "$type" == "DSA" && "$format" == "openpgp" ]]; then
    pqy_row red "$section" "commit signing key ($format $type $bits)" "DSA: deprecated, and NIST disallows it for new signatures" "make a new signing key, e.g. \`gpg --quick-gen-key '<you>' rsa4096 sign\`" "nist-ir-8547,nsa-pp-26-4956"
    return 0
  fi
  verdict=$(pqy_ssh_key_verdict "$bits" "$type")
  IFS="$PQY_FS" read -r flag finding fix srcs <<<"$verdict"
  [[ "$flag" == "amber" && "$type" =~ ^(ED25519|ECDSA) ]] && fix="keep it for now, but $fix384"
  [[ "$flag" != "green" && "$format" == "openpgp" && "$type" == "RSA" ]] && fix="\`gpg --quick-gen-key '<you>' rsa4096 sign\`, then update \`user.signingkey\`"
  [[ "$format" == "ssh" ]] && srcs="$srcs,git-234"
  pqy_row "$flag" "$section" "commit signing key ($format $type $bits)" "$finding" "$fix" "$srcs"
}

# shellcheck disable=SC2120 # arguments are only passed by the tests
function audit_git() {
  # audit_git [object-format|"" (not a repo)] [git version string] [gpg.format] [user.signingkey] [gpg colons]
  # with no arguments, read everything from git (cwd repo + global/local config); read-only
  local objfmt vstring format key colons
  if (($# == 0)); then
    command -v git >/dev/null 2>&1 || return 0
    vstring=$(git --version 2>/dev/null | head -1)
    objfmt=$(git rev-parse --show-object-format 2>/dev/null)
    format=$(git config --get gpg.format 2>/dev/null)
    key=$(git config --get user.signingkey 2>/dev/null)
    colons=""
    if [[ "${format:-openpgp}" == "openpgp" && -n "$key" ]] && command -v gpg >/dev/null 2>&1; then
      colons=$(gpg --batch --list-keys --with-colons "$key" 2>/dev/null)
    fi
  else
    objfmt="${1:-}" vstring="${2:-}" format="${3:-}" key="${4:-}" colons="${5:-}"
  fi
  if [[ -n "$vstring" ]]; then
    pqy_git_version_verdict "$vstring"
    pqy_git_security_verdict "$vstring"
  fi
  if [[ -n "$objfmt" ]]; then
    local label
    label=$(basename "$(git rev-parse --show-toplevel 2>/dev/null || pwd)")
    pqy_git_objfmt_verdict "$objfmt" "repo $label"
  fi
  pqy_git_signing_rows "${format:-openpgp}" "$key" "$colons"
}

## ---------- report ----------

function pqy_md_escape() {
  echo "${1//|/\\|}"
}

function pqy_section_emoji() {
  # pqy_section_emoji <section name> -> emoji for the report heading
  case "$1" in
  "SSH client keys") echo "🔑" ;;
  "SSH key exchange") echo "🤝" ;;
  "SSH client config") echo "⚙️" ;;
  "SSH server") echo "🖥️" ;;
  "SSH remote hosts") echo "📡" ;;
  "OpenSSL") echo "🔐" ;;
  "nginx" | "apache") echo "🌐" ;;
  "Let's Encrypt / certbot") echo "📜" ;;
  TLS*) echo "🔒" ;;
  "Git") echo "🌿" ;;
  *) echo "🔎" ;;
  esac
}

function pqy_write_report() {
  # pqy_write_report <rows.tsv> <report.md> <sources.tsv>
  local rows="$1" report="$2" srcfile="$3"
  [[ -r "$srcfile" ]] || IO:die "sources file [$srcfile] not found"
  declare -A src_pub=() src_pubr=() src_title=() src_url=()
  local id pub checked publisher title url newest=""
  while IFS=$'\t' read -r id pub checked publisher title url; do
    [[ "$id" == "id" || -z "$id" ]] && continue
    src_pub[$id]="$pub"
    src_pubr[$id]="$publisher"
    src_title[$id]="$title"
    src_url[$id]="$url"
    [[ "$checked" > "$newest" ]] && newest="$checked"
  done <"$srcfile"

  local n_green n_amber n_red
  n_green=$(awk -F"$PQY_FS" '$1=="green"' "$rows" | wc -l | tr -d ' ')
  n_amber=$(awk -F"$PQY_FS" '$1=="amber"' "$rows" | wc -l | tr -d ' ')
  n_red=$(awk -F"$PQY_FS" '$1=="red"' "$rows" | wc -l | tr -d ' ')
  local age stale=""
  age=$(pqy_days_since "$newest" 2>/dev/null || echo 0)
  ((age > 90)) && stale=" ⚠ **sources are $age days old: re-check them before trusting this report**"

  local cite
  function _cite() {
    # _cite "id1,id2" -> "[^id1] (date) [^id2] (date)"
    local ids="$1" out="" one
    for one in $(tr ',' '\n' <<<"$ids"); do
      [[ -z "$one" ]] && continue
      if [[ -z "${src_pub[$one]:-}" ]]; then
        IO:alert "unknown source id [$one]"
        out="$out [missing source: $one]"
        continue
      fi
      out="$out [^$one] (${src_pub[$one]})"
    done
    echo "$out"
  }

  {
    echo "# 🛡️ Post-quantum safety report: $(hostname -s 2>/dev/null || hostname)"
    echo ""
    echo "- 📅 **Date:** $(date +%Y-%m-%d)"
    echo "- 💻 **System:** $(uname -sr), $(ssh -V 2>&1 | head -1)"
    echo "- 🛠️ **Generated by:** \`$script_prefix\` $script_version ($script_basename)"
    echo "- 📚 **Sources last checked:** ${newest:-unknown}$stale"
    echo ""
    echo "📊 **Summary:** $n_green 🟢 fine · $n_amber 🟡 flagged / weaker than recommended · $n_red 🔴 broken now or by a hard deadline"
    echo ""
    echo "## 📰 Background"
    echo ""
    echo "- 🏛️ On 2026-12-02 the White House cyber office (ONCD), the NSA and CISA said American AI companies had disclosed discoveries that \"impact the security of some cryptography currently in use\", but \"do not present an immediate and widespread threat\"; no algorithm was named$(_cite cisa-joint)."
    echo "- 🇺🇸 In December 2026 the NSA told national security systems to speed up the move to post-quantum cryptography, and to flag every elliptic curve other than P-384/P-521 for ECDH or ECDSA, and EdDSA$(_cite nsa-pp-26-4956,cso-nsa)."
    echo "- 🤝 On 2026-12-02 nine companies (Amazon, Anthropic, Apple, Cloudflare, Google, Meta, Microsoft, OpenAI, Oracle) backed that guidance and urged organizations to move to NIST's post-quantum standards \"as soon as possible\", without setting a deadline$(_cite pq-joint-statement)."
    echo "- 📏 NIST deprecates all quantum-vulnerable signatures and key exchange (RSA, ECDSA, EdDSA, DH) after 2030 and disallows them after 2035$(_cite nist-ir-8547)."
    echo "- 🌐 On 2026-12-03 Google announced that Chrome will stop trusting CA keys using ECDSA P-256 from $PQY_CHROME_CUTOFF$(_cite chrome-p256,ctlogs-p256)."
    echo "- 🤖 Anthropic and OpenAI said their unreleased models found weaknesses in \"some of the cryptography that protects the internet\", without naming an algorithm$(_cite ai-labs-joint)."
    echo "- 🧮 On 2026-12-16 a self-published preprint claimed a deterministic subexponential (L_q[1/2,√12]) algorithm for the elliptic-curve discrete logarithm problem$(_cite ecdlp-lhalf-2026,aaronson-ecdlp-comment). It is unverified: not peer-reviewed, primarily AI-generated, no end-to-end machine-checked proof and no implementation. **Its own constant puts a 256-bit curve at about 2^152 operations, against 2^128 for Pollard rho** — slower than a 1990s attack for every deployed curve, with the crossover near 392 bits. Subexponential is not polynomial. The flags below do not take it into account; the hedge is hybrid key exchange, which is already checked above."
    echo "- ⚠️ **RSA caveat:** on 2026-12-02 Cloudflare's CEO said he had been briefed and told people to \"assume anything that uses RSA or Elliptic Curve cryptography\" is affected, without naming a key size, curve or source; press reports say the findings do not compromise RSA-2048$(_cite gizmodo-prince,ai-labs-joint). Until something is published, pqy keeps RSA-3072+ and P-384 as 🟢 fallbacks: read them as the least-bad classical choice, not as safe for the long term. Only the post-quantum key exchange (ML-KEM) is out of scope of these warnings."
    echo "- ✅ No public break of P-256 or Curve25519 has been demonstrated; the 🟡 flags below follow the NSA list, not a known attack$(_cite bitsight-p256,valsorda-nsa)."
    echo ""
    local section flag item finding fix srcs icon
    local sections=()
    mapfile -t sections < <(cut -d"$PQY_FS" -f2 "$rows" | awk '!seen[$0]++')
    for section in "${sections[@]}"; do
      echo "## $(pqy_section_emoji "$section") $section"
      echo ""
      echo "| | Item | Finding | Fix |"
      echo "|---|---|---|---|"
      while IFS="$PQY_FS" read -r flag sec item finding fix srcs; do
        [[ "$sec" == "$section" ]] || continue
        case "$flag" in
        green) icon="🟢" ;;
        amber) icon="🟡" ;;
        red) icon="🔴" ;;
        *) icon="⚪" ;;
        esac
        cite=$(_cite "$srcs")
        [[ -z "$fix" ]] && fix="–"
        echo "| $icon | $(pqy_md_escape "$item") | $(pqy_md_escape "$finding")$cite | $(pqy_md_escape "$fix") |"
      done <"$rows"
      echo ""
    done
  } >"$report"
  # footnotes for every source id cited above, in order of first use
  local cited=()
  mapfile -t cited < <(grep -oE '\[\^[a-z0-9-]+\]' "$report" | tr -d '[]^' | awk '!seen[$0]++')
  {
    echo "## 📚 Sources"
    echo ""
    for id in "${cited[@]}"; do
      echo "[^$id]: ${src_pubr[$id]}, \"${src_title[$id]}\" (${src_pub[$id]}), <${src_url[$id]}>"
      echo ""
    done
    echo "🔒 _pqy is read-only: it changed nothing on this machine. Fixes are suggestions to review before running._"
  } >>"$report"
}

#####################################################################
################### DO NOT MODIFY BELOW THIS LINE ###################
#####################################################################

action=""
error_prefix=""
git_repo_remote=""
git_repo_root=""
install_package=""
os_kernel=""
os_machine=""
os_name=""
os_version=""
script_basename=""
script_hash="?"
script_lines="?"
script_prefix=""
shell_brand=""
shell_version=""
temp_files=()

# set strict mode -  via http://redsymbol.net/articles/unofficial-bash-strict-mode/
# removed -e because it made basic [[ testing ]] difficult
set -uo pipefail
IFS=$'\n\t'
FORCE=0
help=0

#to enable VERBOSE even before option parsing
VERBOSE=0
[[ $# -gt 0 ]] && [[ $1 == "-v" ]] && VERBOSE=1

#to enable QUIET even before option parsing
QUIET=0
[[ $# -gt 0 ]] && [[ $1 == "-q" ]] && QUIET=1

txtReset=""
txtError=""
txtInfo=""
txtInfo=""
txtWarn=""
txtBold=""
txtItalic=""
txtUnderline=""

char_succes="OK "
char_fail="!! "
char_alert="?? "
char_wait="..."
info_icon="(i)"
config_icon="[c]"
clean_icon="[c]"
require_icon="[r]"

### stdIO:print/stderr output
function IO:initialize() {
  script_started_at="$(Tool:time)"
  IO:debug "script $script_basename started at $script_started_at"

  [[ "${BASH_SOURCE[0]:-}" != "${0}" ]] && sourced=1 || sourced=0
  [[ -t 1 ]] && piped=0 || piped=1 # detect if output is piped
  if [[ $piped -eq 0 && -n "$TERM" ]]; then
    txtReset=$(tput sgr0)
    txtError=$(tput setaf 160)
    txtInfo=$(tput setaf 2)
    txtWarn=$(tput setaf 214)
    txtBold=$(tput bold)
    txtItalic=$(tput sitm)
    txtUnderline=$(tput smul)
  fi

  [[ $(echo -e '\xe2\x82\xac') == '€' ]] && unicode=1 || unicode=0 # detect if unicode is supported
  if [[ $unicode -gt 0 ]]; then
    char_succes="✅"
    char_fail="⛔"
    char_alert="✴️"
    char_wait="⏳"
    info_icon="🌼"
    config_icon="🌱"
    clean_icon="🧽"
    require_icon="🔌"
  fi
  error_prefix="${txtError}>${txtReset}"
}

function IO:print() {
  ((QUIET)) && true || printf '%b\n' "$*"
}

function IO:debug() {
  ((VERBOSE)) && IO:print "${txtInfo}# $* ${txtReset}" >&2
  true
}

function IO:die() {
  IO:print "${txtError}${char_fail} $script_basename${txtReset}: $*" >&2
  Os:beep
  Script:exit
}

function IO:alert() {
  IO:print "${txtWarn}${char_alert}${txtReset}: ${txtUnderline}$*${txtReset}" >&2
}

function IO:success() {
  IO:print "${txtInfo}${char_succes}${txtReset}  ${txtBold}$*${txtReset}"
}

function IO:announce() {
  IO:print "${txtInfo}${char_wait}${txtReset}  ${txtItalic}$*${txtReset}"
  sleep 1
}

function IO:progress() {
  ((QUIET)) || (
    local screen_width
    screen_width=$(tput cols 2>/dev/null || echo 80)
    local rest_of_line
    rest_of_line=$((screen_width - 5))

    if ((piped)); then
      IO:print "... $*" >&2
    else
      printf "... %-${rest_of_line}b\r" "$*                                             " >&2
    fi
  )
}

function IO:countdown() {
  local seconds=${1:-5}
  local message=${2:-Countdown :}
  local i

  if ((piped)); then
    IO:print "$message $seconds seconds"
  else
    for ((i = 0; i < "$seconds"; i++)); do
      IO:progress "${txtInfo}$message $((seconds - i)) seconds${txtReset}"
      sleep 1
    done
    IO:print "                         "
  fi
}

### interactive
function IO:confirm() {
  ((FORCE)) && return 0
  read -r -p "$1 [y/N] " -n 1
  echo " "
  [[ $REPLY =~ ^[Yy]$ ]]
}

function IO:question() {
  local ANSWER
  local DEFAULT=${2:-}
  read -r -p "$1 ($DEFAULT) > " ANSWER
  [[ -z "$ANSWER" ]] && echo "$DEFAULT" || echo "$ANSWER"
}

function IO:log() {
  [[ -n "${log_file:-}" ]] && echo "$(date '+%H:%M:%S') | $*" >>"$log_file"
}

function Tool:calc() {
  awk "BEGIN {print $*} ; "
}

function Tool:round() {
  local number="${1}"
  local decimals="${2:-0}"

  awk "BEGIN {print sprintf( \"%.${decimals}f\" , $number )};"
}

function Tool:time() {
  if [[ $(command -v perl) ]]; then
    perl -MTime::HiRes=time -e 'printf "%f\n", time'
  elif [[ $(command -v php) ]]; then
    php -r 'printf("%f\n",microtime(true));'
  elif [[ $(command -v python) ]]; then
    python -c 'import time; print(time.time()) '
  elif [[ $(command -v python3) ]]; then
    python3 -c 'import time; print(time.time()) '
  elif [[ $(command -v node) ]]; then
    node -e 'console.log(+new Date() / 1000)'
  elif [[ $(command -v ruby) ]]; then
    ruby -e 'STDOUT.puts(Time.now.to_f)'
  else
    date '+%s.000'
  fi
}

function Tool:throughput() {
  local time_started="$1"
  [[ -z "$time_started" ]] && time_started="$script_started_at"
  local operations="${2:-1}"
  local name="${3:-operation}"

  local time_finished
  local duration
  local seconds
  time_finished="$(Tool:time)"
  duration="$(Tool:calc "$time_finished - $time_started")"
  seconds="$(Tool:round "$duration")"
  local ops
  if [[ "$operations" -gt 1 ]]; then
    if [[ $operations -gt $seconds ]]; then
      ops=$(Tool:calc "$operations / $duration")
      ops=$(Tool:round "$ops" 3)
      duration=$(Tool:round "$duration" 2)
      IO:print "$operations $name finished in $duration secs: $ops $name/sec"
    else
      ops=$(Tool:calc "$duration / $operations")
      ops=$(Tool:round "$ops" 3)
      duration=$(Tool:round "$duration" 2)
      IO:print "$operations $name finished in $duration secs: $ops sec/$name"
    fi
  else
    duration=$(Tool:round "$duration" 2)
    IO:print "$name finished in $duration secs"
  fi
}

function Tool:pick() {
  # pick one option from a list, interactively
  # usage: <<< "option1\noption2" Tool:pick [prompt] [other] [default] [timeout]
  #   input  : options as lines on stdin
  #   output : the chosen option on stdout (empty + return 1 when cancelled or no options)
  #   prompt : text shown with the list (default: "Pick one:")
  #   other  : when non-empty, an extra option with this label is added ("1" = "other: ...")
  #            choosing it lets the user type their own answer, which is returned instead
  #   default: returned when no choice can be made: on timeout, when FORCE is set,
  #            or when there is no terminal to ask on (cron, CI, ...); defaults to the first option
  #   timeout: seconds to wait for a choice before returning the default (0 = wait forever)
  # uses fzf if available, otherwise gum, otherwise a bash-only numbered menu
  local prompt="${1:-Pick one:}"
  local other_option="${2:-}"
  local default="${3:-}"
  local timeout="${4:-0}"
  [[ "$other_option" == "1" ]] && other_option="other: ..."

  local -a options=()
  local line
  while IFS= read -r line; do
    [[ -n "$line" ]] && options+=("$line")
  done
  ((${#options[@]} == 0)) && return 1
  [[ -z "$default" ]] && default="${options[0]}"
  [[ -n "$other_option" ]] && options+=("$other_option")

  # non-interactive: forced, or no terminal to ask on -> use the default
  if ((FORCE)) || ! Os:has_tty; then
    echo "$default"
    return 0
  fi

  local hint=""
  ((timeout > 0)) && hint=" (default '$default' after ${timeout}s)"
  local -a read_timeout=()
  ((timeout > 0)) && read_timeout=(-t "$timeout")

  local choice="" timed_out=0
  if [[ $(command -v fzf) ]]; then
    choice=$(printf '%s\n' "${options[@]}" | Tool:_pick_timeout "$timeout" fzf --height="~40%" --layout=reverse --header="$prompt$hint")
    [[ "$choice" == $'\a' ]] && timed_out=1
  elif [[ $(command -v gum) ]]; then
    choice=$(Tool:_pick_timeout "$timeout" gum choose --header="$prompt$hint" "${options[@]}")
    [[ "$choice" == $'\a' ]] && timed_out=1
  else
    # bash-only numbered menu (like 'select', but with timeout support)
    # stdin was used for the options, so read the answer from the terminal
    local reply i status
    for i in "${!options[@]}"; do
      printf '%2d) %s\n' "$((i + 1))" "${options[$i]}" >&2
    done
    while true; do
      IFS= read -r ${read_timeout[@]+"${read_timeout[@]}"} -p "$prompt$hint " reply </dev/tty
      status=$?
      ((status > 128)) && timed_out=1 && echo >&2 && break # timeout
      ((status > 0)) && break                             # ctrl-d / no input
      if [[ "$reply" =~ ^[0-9]+$ ]] && ((reply >= 1 && reply <= ${#options[@]})); then
        choice="${options[reply - 1]}"
        break
      fi
    done
  fi
  if ((timed_out)); then
    echo "$default"
    return 0
  fi
  if [[ -n "$other_option" && "$choice" == "$other_option" ]]; then
    # let the user type their own answer
    choice=""
    IFS= read -r ${read_timeout[@]+"${read_timeout[@]}"} -p "$prompt$hint " choice </dev/tty
    if (($? > 128)); then # timeout
      echo >&2
      echo "$default"
      return 0
    fi
    choice="$(Str:trim "$choice")"
  fi
  [[ -z "$choice" ]] && return 1
  echo "$choice"
}

function Tool:_pick_timeout() {
  # run an interactive picker (fzf/gum) with a timeout, used by Tool:pick
  # usage: Tool:_pick_timeout <seconds> <command> [args...]
  # after <seconds> the picker is terminated and a BEL character is output instead
  # <seconds> = 0: no timeout
  local seconds="$1"
  shift
  if ((seconds <= 0)); then
    "$@"
    return $?
  fi
  local marker
  marker="$(mktemp)"
  rm -f "$marker"
  "$@" <&0 & # keep stdin (the options), a background command would get /dev/null otherwise
  local pid=$!
  # watchdog: without stdout/stderr, so it does not keep the caller's pipe open after the pick
  (
    sleep "$seconds" || exit 0 # killed before the timeout: do nothing
    touch "$marker"
    kill "$pid" 2>/dev/null
  ) >/dev/null 2>&1 &
  local watchdog=$!
  wait "$pid"
  local status=$?
  local timed_out=0
  [[ -f "$marker" ]] && timed_out=1
  # stop the watchdog (its sleep first, so the watchdog exits without firing)
  [[ $(command -v pkill) ]] && pkill -P "$watchdog" 2>/dev/null
  kill "$watchdog" 2>/dev/null
  wait "$watchdog" 2>/dev/null
  rm -f "$marker"
  if ((timed_out)); then
    stty sane 2>/dev/null </dev/tty # in case the picker did not restore the terminal
    printf '\a'
    return 0
  fi
  return $status
}

function Os:has_tty() {
  # true when there is a terminal to interact with (false in cron, CI, pipes without a tty)
  ( : </dev/tty ) 2>/dev/null
}

### string processing

function Str:trim() {
  local var="$*"
  # remove leading whitespace characters
  var="${var#"${var%%[![:space:]]*}"}"
  # remove trailing whitespace characters
  var="${var%"${var##*[![:space:]]}"}"
  printf '%s' "$var"
}

function Str:lower() {
  if [[ -n "$1" ]]; then
    local input="$*"
    echo "${input,,}"
  else
    awk '{print tolower($0)}'
  fi
}

function Str:upper() {
  if [[ -n "$1" ]]; then
    local input="$*"
    echo "${input^^}"
  else
    awk '{print toupper($0)}'
  fi
}

function Str:ascii() {
  # remove all characters with accents/diacritics to latin alphabet
  # shellcheck disable=SC2020
  sed 'y/àáâäæãåāǎçćčèéêëēėęěîïííīįìǐłñńôöòóœøōǒõßśšûüǔùǖǘǚǜúūÿžźżÀÁÂÄÆÃÅĀǍÇĆČÈÉÊËĒĖĘĚÎÏÍÍĪĮÌǏŁÑŃÔÖÒÓŒØŌǑÕẞŚŠÛÜǓÙǕǗǙǛÚŪŸŽŹŻ/aaaaaaaaaccceeeeeeeeiiiiiiiilnnooooooooosssuuuuuuuuuuyzzzAAAAAAAAACCCEEEEEEEEIIIIIIIILNNOOOOOOOOOSSSUUUUUUUUUUYZZZ/'
}

function Str:slugify() {
  # Str:slugify <input> <separator>
  # Str:slugify "Jack, Jill & Clémence LTD"      => jack-jill-clemence-ltd
  # Str:slugify "Jack, Jill & Clémence LTD" "_"  => jack_jill_clemence_ltd
  separator="${2:-}"
  [[ -z "$separator" ]] && separator="-"
  Str:lower "$1" |
    Str:ascii |
    awk '{
          gsub(/[\[\]@#$%^&*;,.:()<>!?\/+=_]/," ",$0);
          gsub(/^  */,"",$0);
          gsub(/  *$/,"",$0);
          gsub(/  */,"-",$0);
          gsub(/[^a-z0-9\-]/,"");
          print;
          }' |
    sed "s/-/$separator/g"
}

function Str:title() {
  # Str:title <input> <separator>
  # Str:title "Jack, Jill & Clémence LTD"     => JackJillClemenceLtd
  # Str:title "Jack, Jill & Clémence LTD" "_" => Jack_Jill_Clemence_Ltd
  separator="${2:-}"
  # shellcheck disable=SC2020
  Str:lower "$1" |
    tr 'àáâäæãåāçćčèéêëēėęîïííīįìłñńôöòóœøōõßśšûüùúūÿžźż' 'aaaaaaaaccceeeeeeeiiiiiiilnnoooooooosssuuuuuyzzz' |
    awk '{ gsub(/[\[\]@#$%^&*;,.:()<>!?\/+=_-]/," ",$0); print $0; }' |
    awk '{
          for (i=1; i<=NF; ++i) {
              $i = toupper(substr($i,1,1)) tolower(substr($i,2))
          };
          print $0;
          }' |
    sed "s/ /$separator/g" |
    cut -c1-50
}

function Str:digest() {
  local length=${1:-6}
  if [[ -n $(command -v md5sum) ]]; then
    # regular linux
    md5sum | cut -c1-"$length"
  else
    # macos
    md5 | cut -c1-"$length"
  fi
}

# Gha: function should only be run inside of a Github Action

function Gha:finish() {
  [[ -z "${RUNNER_OS:-}" ]] && IO:die "This should only run inside a Github Action, don't run it on your machine"
  local timestamp message
  git config user.name "Bashew Runner"
  git config user.email "actions@users.noreply.github.com"
  git add -A
  timestamp="$(date -u)"
  message="$timestamp < $script_basename $script_version"
  IO:print "Commit Message: $message"
  git commit -m "${message}" || exit 0
  git pull --rebase
  git push
  IO:success "Commit OK!"
}

trap "IO:die \"ERROR \$? after \$SECONDS seconds \n\
\${error_prefix} last command : '\$BASH_COMMAND' \" \
\$(< \$script_install_path awk -v lineno=\$LINENO \
'NR == lineno {print \"\${error_prefix} from line \" lineno \" : \" \$0}')" INT TERM EXIT
# cf https://askubuntu.com/questions/513932/what-is-the-bash-command-variable-good-for

Script:exit() {
  local temp_file
  for temp_file in "${temp_files[@]-}"; do
    [[ -f "$temp_file" ]] && (
      IO:debug "Delete temp file [$temp_file]"
      rm -f "$temp_file"
    )
  done
  trap - INT TERM EXIT
  IO:debug "$script_basename finished after $SECONDS seconds"
  exit 0
}

Script:check_version() {
  (
    # shellcheck disable=SC2164
    pushd "$script_install_folder" &>/dev/null
    if [[ -d .git ]]; then
      local remote
      remote="$(git remote -v | grep fetch | awk 'NR == 1 {print $2}')"
      IO:progress "Check for updates - $remote"
      git remote update &>/dev/null
      if [[ $(git rev-list --count "HEAD...HEAD@{upstream}" 2>/dev/null) -gt 0 ]]; then
        IO:print "There is a more recent update of this script - run <<$script_prefix update>> to update"
      else
        IO:progress "                                         "
      fi
    fi
    # shellcheck disable=SC2164
    popd &>/dev/null
  )
}

Script:git_pull() {
  # run in background to avoid problems with modifying a running interpreted script
  (
    sleep 1
    cd "$script_install_folder" && git pull
  ) &
}

Script:install() {
  # install everything this script needs to run: required binaries, a symlink in the PATH
  # and bash/zsh completion - all steps are optional and can be skipped
  IO:announce "Install [$script_prefix] on this machine"
  Script:install_requirements
  Script:install_symlink
  Script:install_completion
  IO:success "[$script_prefix] is ready to use"
}

Script:install_requirements() {
  # check all binaries this script needs (from the Os:require calls) and install the missing ones
  local requirements=()
  local requirement binary hint instructions words
  IO:print "${txtInfo}1. requirements${txtReset}"
  mapfile -t requirements < <(Script:list_requirements)
  if [[ ${#requirements[@]} -eq 0 ]]; then
    IO:print "   no external programs required"
    return 0
  fi
  for requirement in "${requirements[@]-}"; do
    [[ -z "$requirement" ]] && continue
    binary="${requirement%%$'\t'*}"
    hint="${requirement#*$'\t'}"
    if command -v "$binary" &>/dev/null; then
      IO:success "   [$binary] is installed"
      continue
    fi
    words=$(echo "$hint" | wc -w)
    instructions="$install_package $binary"
    [[ $words -eq 1 ]] && instructions="$install_package $hint"
    [[ $words -gt 1 ]] && instructions="$hint"
    instructions="$(Str:trim "$instructions")"
    if [[ -z "$instructions" ]]; then
      IO:alert "   [$binary] is missing - no idea how to install it on $os_name"
      continue
    fi
    if IO:confirm "   [$binary] is missing - install it with <<$instructions>>?"; then
      eval "$instructions"
    else
      IO:alert "   [$binary] is missing - install it later with: $instructions"
    fi
  done
}

Script:list_requirements() {
  # list every binary this script needs, as <binary><tab><install hint>
  # only real calls are used, not the ones in comments or in the documentation
  grep -E '^[[:space:]]*Os:require[[:space:]]+"' "$script_install_path" |
    awk '
    BEGIN { FS="\"" }
    NF >= 3 { print $2 "\t" (NF >= 5 ? $4 : "") }
    ' |
    sort -u
}

Script:install_symlink() {
  # make this script callable as [$script_prefix] from anywhere
  local folder link_path link_target script_target
  local bin_folder=""
  script_target="$script_install_folder/$(basename "$script_install_path")" # always use the absolute path for the symlink
  IO:print "${txtInfo}2. symlink${txtReset}"
  if [[ "$script_target" == *"/.basher/"* ]] || [[ -n "${BASHER_ROOT:-}" && "$script_target" == "${BASHER_ROOT:-}/"* ]]; then
    IO:print "   skipped: [$script_prefix] was installed with basher, which takes care of this"
    return 0
  fi
  for folder in "$HOME/.local/bin" "$HOME/bin" "/usr/local/bin"; do
    [[ -d "$folder" ]] && [[ -w "$folder" ]] && bin_folder="$folder" && break
  done
  if [[ -z "$bin_folder" ]]; then
    if IO:confirm "   no writable folder found - create [$HOME/.local/bin]?"; then
      mkdir -p "$HOME/.local/bin"
      bin_folder="$HOME/.local/bin"
    else
      IO:alert "   skipped: no writable folder found ($HOME/.local/bin, $HOME/bin, /usr/local/bin)"
      return 0
    fi
  fi
  [[ ":$PATH:" == *":$bin_folder:"* ]] || IO:alert "   [$bin_folder] is not in your PATH - add: export PATH=\"$bin_folder:\$PATH\""
  link_path="$bin_folder/$script_prefix"
  if [[ -e "$link_path" ]]; then
    link_target="$(Os:follow_link "$link_path")"
    if [[ "$link_target" == "$script_target" ]]; then
      IO:success "   [$link_path] already points to this script"
    else
      IO:alert "   skipped: [$link_path] already exists and points to [$link_target]"
    fi
    return 0
  fi
  if IO:confirm "   create symlink [$link_path]?"; then
    ln -s "$script_target" "$link_path"
    IO:success "   $link_path -> $script_target"
  fi
}

Script:install_completion() {
  # generate the completion script and activate it in the bash/zsh startup files
  local completion_folder="$HOME/.bash_completion.d"
  local completion_file="$completion_folder/$script_prefix"
  IO:print "${txtInfo}3. completion${txtReset}"
  Os:folder "$completion_folder" 3650
  Script:completion >"$completion_file"
  IO:success "   $completion_file"
  Script:install_startup "$HOME/.bashrc" "source \"$completion_file\""
  Script:install_startup "$HOME/.zshrc" "autoload -U +X bashcompinit && bashcompinit && source \"$completion_file\""
}

Script:install_startup() {
  # add a line to a shell startup file, but only once
  local startup_file="$1"
  local startup_line="$2"
  if [[ ! -f "$startup_file" ]]; then
    IO:debug "$config_icon skip [$startup_file]: does not exist"
    return 0
  fi
  if grep -q -F "$startup_line" "$startup_file"; then
    IO:success "   already activated in [$startup_file]"
    return 0
  fi
  if IO:confirm "   activate completion in [$startup_file]?"; then
    {
      echo ""
      echo "# added by [$script_basename install] on $execution_day"
      echo "$startup_line"
    } >>"$startup_file"
    IO:success "   activated in [$startup_file] - restart your shell to use it"
  fi
}

Script:completion() {
  # generate a bash/zsh completion script, based on the flags/options/choices in Option:config
  local keywords
  keywords="$(Option:config |
    awk '
    BEGIN { FS="|" }
    $1 ~ /flag|option|list|secret/ { print "-" $2 ; print "--" $3 }
    $1 ~ /choice/ { n = split($5, values, ","); for (i = 1; i <= n; i++) print values[i] }
    ' |
    sort -u |
    tr '\n' ' ')"
  keywords="$(Str:trim "$keywords")"
  cat <<END_OF_COMPLETION
# bash/zsh completion for [$script_basename] - generated by [$script_basename install]
_${script_prefix}_completion() {
  local current
  current="\${COMP_WORDS[COMP_CWORD]}"
  # shellcheck disable=SC2207
  COMPREPLY=(\$(compgen -W "$keywords" -- "\$current"))
}
complete -F _${script_prefix}_completion $script_prefix
END_OF_COMPLETION
}

Script:show_tips() {
  ((sourced)) && return 0
  # shellcheck disable=SC2016
  grep <"${BASH_SOURCE[0]}" -v '$0' |
    awk \
      -v green="$txtInfo" \
      -v yellow="$txtWarn" \
      -v reset="$txtReset" \
      '
      /TIP: /  {$1=""; gsub(/«/,green); gsub(/»/,reset); print "*" $0}
      /TIP:> / {$1=""; print " " yellow $0 reset}
      ' |
    awk \
      -v script_basename="$script_basename" \
      -v script_prefix="$script_prefix" \
      '{
      gsub(/\$script_basename/,script_basename);
      gsub(/\$script_prefix/,script_prefix);
      print ;
      }'
}

Script:check() {
  local name
  if [[ -n $(Option:filter flag) ]]; then
    IO:print "## ${txtInfo}boolean flags${txtReset}:"
    Option:filter flag |
      grep -v help |
      while read -r name; do
        declare -p "$name" | cut -d' ' -f3-
      done
  fi

  if [[ -n $(Option:filter option) ]]; then
    IO:print "## ${txtInfo}option defaults${txtReset}:"
    Option:filter option |
      while read -r name; do
        declare -p "$name" | cut -d' ' -f3-
      done
  fi

  if [[ -n $(Option:filter list) ]]; then
    IO:print "## ${txtInfo}list options${txtReset}:"
    Option:filter list |
      while read -r name; do
        declare -p "$name" | cut -d' ' -f3-
      done
  fi

  if [[ -n $(Option:filter param) ]]; then
    if ((piped)); then
      IO:debug "Skip parameters for .env files"
    else
      IO:print "## ${txtInfo}parameters${txtReset}:"
      Option:filter param |
        while read -r name; do
          declare -p "$name" | cut -d' ' -f3-
        done
    fi
  fi

  if [[ -n $(Option:filter choice) ]]; then
    if ((piped)); then
      IO:debug "Skip choices for .env files"
    else
      IO:print "## ${txtInfo}choice${txtReset}:"
      Option:filter choice |
        while read -r name; do
          declare -p "$name" | cut -d' ' -f3-
        done
    fi
  fi

  IO:print "## ${txtInfo}required commands${txtReset}:"
  Script:show_required
}

Option:usage() {
  IO:print "Program : ${txtInfo}$script_basename${txtReset}  by ${txtWarn}$script_author${txtReset}"
  IO:print "Version : ${txtInfo}v$script_version${txtReset} (${txtWarn}$script_modified${txtReset})"
  IO:print "Purpose : ${txtInfo}$script_description${txtReset}"
  echo -n "Usage   : $script_basename"
  Option:config |
    awk '
  BEGIN { FS="|"; OFS=" "; oneline="" ; fulltext="Flags, options and parameters:"}
  $1 ~ /flag/  {
    fulltext = fulltext sprintf("\n    -%1s|--%-12s: [flag] %s [default: off]",$2,$3,$4) ;
    oneline  = oneline " [-" $2 "]"
    }
  $1 ~ /option/  {
    fulltext = fulltext sprintf("\n    -%1s|--%-12s: [option] %s",$2,$3 " <?>",$4) ;
    if($5!=""){fulltext = fulltext "  [default: " $5 "]"; }
    oneline  = oneline " [-" $2 " <" $3 ">]"
    }
  $1 ~ /list/  {
    fulltext = fulltext sprintf("\n    -%1s|--%-12s: [list] %s (array)",$2,$3 " <?>",$4) ;
    fulltext = fulltext "  [default empty]";
    oneline  = oneline " [-" $2 " <" $3 ">]"
    }
  $1 ~ /secret/  {
    fulltext = fulltext sprintf("\n    -%1s|--%s <%s>: [secret] %s",$2,$3,"?",$4) ;
      oneline  = oneline " [-" $2 " <" $3 ">]"
    }
  $1 ~ /param/ {
    if($2 == "1"){
          fulltext = fulltext sprintf("\n    %-17s: [parameter] %s","<"$3">",$4);
          oneline  = oneline " <" $3 ">"
     }
     if($2 == "?"){
          fulltext = fulltext sprintf("\n    %-17s: [parameter] %s (optional)","<"$3">",$4);
          oneline  = oneline " <" $3 "?>"
     }
     if($2 == "n"){
          fulltext = fulltext sprintf("\n    %-17s: [parameters] %s (1 or more)","<"$3">",$4);
          oneline  = oneline " <" $3 " …>"
     }
    }
  $1 ~ /choice/ {
        fulltext = fulltext sprintf("\n    %-17s: [choice] %s","<"$3">",$4);
        if($5!=""){fulltext = fulltext "  [options: " $5 "]"; }
        oneline  = oneline " <" $3 ">"
    }
    END {print oneline; print fulltext}
  '
}

function Option:filter() {
  Option:config | grep "$1|" | cut -d'|' -f3 | sort | grep -v '^\s*$'
}

function Script:show_required() {
  grep 'Os:require' "$script_install_path" |
    grep -v -E '\(\)|grep|# Os:require' |
    awk -v install="# $install_package " '
    function ltrim(s) { sub(/^[ "\t\r\n]+/, "", s); return s }
    function rtrim(s) { sub(/[ "\t\r\n]+$/, "", s); return s }
    function trim(s) { return rtrim(ltrim(s)); }
    NF == 2 {print install trim($2); }
    NF == 3 {print install trim($3); }
    NF > 3  {$1=""; $2=""; $0=trim($0); print "# " trim($0);}
  ' |
    sort -u
}

function Option:initialize() {
  local init_command
  init_command=$(Option:config |
    grep -v "VERBOSE|" |
    awk '
    BEGIN { FS="|"; OFS=" ";}
    $1 ~ /flag/   && $5 == "" {print $3 "=0; "}
    $1 ~ /flag/   && $5 != "" {print $3 "=\"" $5 "\"; "}
    $1 ~ /option/ && $5 == "" {print $3 "=\"\"; "}
    $1 ~ /option/ && $5 != "" {print $3 "=\"" $5 "\"; "}
    $1 ~ /choice/   {print $3 "=\"\"; "}
    $1 ~ /list/     {print $3 "=(); "}
    $1 ~ /secret/   {print $3 "=\"\"; "}
    ')
  if [[ -n "$init_command" ]]; then
    eval "$init_command"
  fi
}

function Option:has_single() { Option:config | grep 'param|1|' >/dev/null; }
function Option:has_choice() { Option:config | grep 'choice|1' >/dev/null; }
function Option:has_optional() { Option:config | grep 'param|?|' >/dev/null; }
function Option:has_multi() { Option:config | grep 'param|n|' >/dev/null; }

function Option:parse() {
  if [[ $# -eq 0 ]]; then
    Option:usage >&2
    Script:exit
  fi

  ## first process all the -x --xxxx flags and options
  while true; do
    # flag <flag> is saved as $flag = 0/1
    # option <option> is saved as $option
    if [[ $# -eq 0 ]]; then
      ## all parameters processed
      break
    fi
    if [[ ! $1 == -?* ]]; then
      ## all flags/options processed
      break
    fi
    local save_option
    save_option=$(Option:config |
      awk -v opt="$1" '
        BEGIN { FS="|"; OFS=" ";}
        $1 ~ /flag/   &&  "-"$2 == opt {print $3"=1"}
        $1 ~ /flag/   && "--"$3 == opt {print $3"=1"}
        $1 ~ /option/ &&  "-"$2 == opt {print $3"=${2:-}; shift"}
        $1 ~ /option/ && "--"$3 == opt {print $3"=${2:-}; shift"}
        $1 ~ /list/ &&  "-"$2 == opt {print $3"+=(${2:-}); shift"}
        $1 ~ /list/ && "--"$3 == opt {print $3"=(${2:-}); shift"}
        $1 ~ /secret/ &&  "-"$2 == opt {print $3"=${2:-}; shift #noshow"}
        $1 ~ /secret/ && "--"$3 == opt {print $3"=${2:-}; shift #noshow"}
        ')
    if [[ -n "$save_option" ]]; then
      if echo "$save_option" | grep shift >>/dev/null; then
        local save_var
        save_var=$(echo "$save_option" | cut -d= -f1)
        IO:debug "$config_icon parameter: ${save_var}=$2"
      else
        IO:debug "$config_icon flag: $save_option"
      fi
      eval "$save_option"
    else
      IO:die "cannot interpret option [$1]"
    fi
    shift
  done

  ((help)) && (
    Option:usage
    Script:check_version
    IO:print "                                  "
    echo "### TIPS & EXAMPLES"
    Script:show_tips

  ) && Script:exit

  local option_list
  local option_count
  local choices
  local single_params
  ## then run through the given parameters
  if Option:has_choice; then
    choices=$(Option:config | awk -F"|" '
      $1 == "choice" && $2 == 1 {print $3}
      ')
    option_list=$(xargs <<<"$choices")
    option_count=$(wc <<<"$choices" -w | xargs)
    IO:debug "$config_icon Expect : $option_count choice(s): $option_list"
    [[ $# -eq 0 ]] && IO:die "need the choice(s) [$option_list]"

    local choices_list
    local valid_choice
    local param
    for param in $choices; do
      [[ $# -eq 0 ]] && IO:die "need choice [$param]"
      [[ -z "$1" ]] && IO:die "need choice [$param]"
      IO:debug "$config_icon Assign : $param=$1"
      # check if choice is in list
      choices_list=$(Option:config | awk -F"|" -v choice="$param" '$1 == "choice" && $3 = choice {print $5}')
      valid_choice=$(tr <<<"$choices_list" "," "\n" | grep "$1")
      [[ -z "$valid_choice" ]] && IO:die "choice [$1] is not valid, should be in list [$choices_list]"

      eval "$param=\"$1\""
      shift
    done
  else
    IO:debug "$config_icon No choices to process"
    choices=""
    option_count=0
  fi

  if Option:has_single; then
    single_params=$(Option:config | awk -F"|" '
      $1 == "param" && $2 == 1 {print $3}
      ')
    option_list=$(xargs <<<"$single_params")
    option_count=$(wc <<<"$single_params" -w | xargs)
    IO:debug "$config_icon Expect : $option_count single parameter(s): $option_list"
    [[ $# -eq 0 ]] && IO:die "need the parameter(s) [$option_list]"

    for param in $single_params; do
      [[ $# -eq 0 ]] && IO:die "need parameter [$param]"
      [[ -z "$1" ]] && IO:die "need parameter [$param]"
      IO:debug "$config_icon Assign : $param=$1"
      eval "$param=\"$1\""
      shift
    done
  else
    IO:debug "$config_icon No single params to process"
    single_params=""
    option_count=0
  fi

  if Option:has_optional; then
    local optional_params
    local optional_count
    optional_params=$(Option:config | grep 'param|?|' | cut -d'|' -f3)
    optional_count=$(wc <<<"$optional_params" -w | xargs)
    IO:debug "$config_icon Expect : $optional_count optional parameter(s): $(echo "$optional_params" | xargs)"

    for param in $optional_params; do
      IO:debug "$config_icon Assign : $param=${1:-}"
      eval "$param=\"${1:-}\""
      shift
    done
  else
    IO:debug "$config_icon No optional params to process"
    optional_params=""
    optional_count=0
  fi

  if Option:has_multi; then
    #IO:debug "Process: multi param"
    local multi_count
    local multi_param
    multi_count=$(Option:config | grep -c 'param|n|')
    multi_param=$(Option:config | grep 'param|n|' | cut -d'|' -f3)
    IO:debug "$config_icon Expect : $multi_count multi parameter: $multi_param"
    ((multi_count > 1)) && IO:die "cannot have >1 'multi' parameter: [$multi_param]"
    ((multi_count > 0)) && [[ $# -eq 0 ]] && IO:die "need the (multi) parameter [$multi_param]"
    # save the rest of the params in the multi param
    if [[ -n "$*" ]]; then
      IO:debug "$config_icon Assign : $multi_param=$*"
      eval "$multi_param=( $* )"
    fi
  else
    multi_count=0
    multi_param=""
    [[ $# -gt 0 ]] && IO:die "cannot interpret extra parameters"
  fi
}

function Os:require() {
  local install_instructions
  local binary
  local words
  local path_binary
  # $1 = binary that is required
  binary="$1"
  path_binary=$(command -v "$binary" 2>/dev/null)
  [[ -n "$path_binary" ]] && IO:debug "️$require_icon required [$binary] -> $path_binary" && return 0
  # during the [install] action, Script:install takes care of the missing binaries, so don't die here
  [[ "${action,,}" == "install" ]] && IO:debug "$require_icon missing [$binary] - will be installed by [install]" && return 0
  # $2 = how to install it
  IO:alert "$script_basename needs [$binary] but it cannot be found"
  words=$(echo "${2:-}" | wc -w)
  install_instructions="$install_package $1"
  [[ $words -eq 1 ]] && install_instructions="$install_package $2"
  [[ $words -gt 1 ]] && install_instructions="${2:-}"
  if ((FORCE)); then
    IO:announce "Installing [$1] ..."
    eval "$install_instructions"
  else
    IO:alert "1) install package  : $install_instructions"
    IO:alert "2) check path       : export PATH=\"[path of your binary]:\$PATH\""
    IO:die "Missing program/script [$binary]"
  fi
}

function Os:folder() {
  if [[ -n "$1" ]]; then
    local folder="$1"
    local max_days=${2:-365}
    if [[ ! -d "$folder" ]]; then
      IO:debug "$clean_icon Create folder : [$folder]"
      mkdir -p "$folder"
    else
      IO:debug "$clean_icon Cleanup folder: [$folder] - delete files older than $max_days day(s)"
      find "$folder" -mtime "+$max_days" -type f -exec rm {} \;
    fi
  fi
}

function Os:follow_link() {
  [[ ! -L "$1" ]] && echo "$1" && return 0 ## if it's not a symbolic link, return immediately
  local file_folder link_folder link_name symlink
  file_folder="$(dirname "$1")"                                                                                   ## check if file has absolute/relative/no path
  [[ "$file_folder" != /* ]] && file_folder="$(cd -P "$file_folder" &>/dev/null && pwd)"                          ## a relative path was given, resolve it
  symlink=$(readlink "$1")                                                                                        ## follow the link
  link_folder=$(dirname "$symlink")                                                                               ## check if link has absolute/relative/no path
  [[ -z "$link_folder" ]] && link_folder="$file_folder"                                                           ## if no link path, stay in same folder
  [[ "$link_folder" == \.* ]] && link_folder="$(cd -P "$file_folder" && cd -P "$link_folder" &>/dev/null && pwd)" ## a relative link path was given, resolve it
  link_name=$(basename "$symlink")
  IO:debug "$info_icon Symbolic ln: $1 -> [$link_folder/$link_name]"
  Os:follow_link "$link_folder/$link_name" ## recurse
}

function Os:notify() {
  # cf https://levelup.gitconnected.com/5-modern-bash-scripting-techniques-that-only-a-few-programmers-know-4abb58ddadad
  local message="$1"
  local source="${2:-$script_basename}"

  [[ -n $(command -v notify-send) ]] && notify-send "$source" "$message"                                      # for Linux
  [[ -n $(command -v osascript) ]] && osascript -e "display notification \"$message\" with title \"$source\"" # for MacOS
}

function Os:busy() {
  # show spinner as long as process $pid is running
  local pid="$1"
  local message="${2:-}"
  local frames=("|" "/" "-" "\\")
  (
    while kill -0 "$pid" &>/dev/null; do
      for frame in "${frames[@]}"; do
        printf "\r[ $frame ] %s..." "$message"
        sleep 0.5
      done
    done
    printf "\n"
  )
}

function Os:beep() {
  if [[ -n "$TERM" ]]; then
    tput bel
  fi
}

function Script:meta() {

  script_prefix=$(basename "${BASH_SOURCE[0]}" .sh)
  script_basename=$(basename "${BASH_SOURCE[0]}")
  execution_day=$(date "+%Y-%m-%d")

  script_install_path="${BASH_SOURCE[0]}"
  IO:debug "$info_icon Script path: $script_install_path"
  script_install_path=$(Os:follow_link "$script_install_path")
  IO:debug "$info_icon Linked path: $script_install_path"
  script_install_folder="$(cd -P "$(dirname "$script_install_path")" && pwd)"
  IO:debug "$info_icon In folder  : $script_install_folder"
  if [[ -f "$script_install_path" ]]; then
    script_hash=$(Str:digest <"$script_install_path" 8)
    script_lines=$(awk <"$script_install_path" 'END {print NR}')
  fi

  # get shell/operating system/versions
  shell_brand="sh"
  shell_version="?"
  [[ -n "${ZSH_VERSION:-}" ]] && shell_brand="zsh" && shell_version="$ZSH_VERSION"
  [[ -n "${BASH_VERSION:-}" ]] && shell_brand="bash" && shell_version="$BASH_VERSION"
  [[ -n "${FISH_VERSION:-}" ]] && shell_brand="fish" && shell_version="$FISH_VERSION"
  [[ -n "${KSH_VERSION:-}" ]] && shell_brand="ksh" && shell_version="$KSH_VERSION"
  IO:debug "$info_icon Shell type : $shell_brand - version $shell_version"
  if [[ "$shell_brand" == "bash" && "${BASH_VERSINFO:-0}" -lt 4 ]]; then
    IO:die "Bash version 4 or higher is required - current version = ${BASH_VERSINFO:-0}"
  fi

  os_kernel=$(uname -s)
  os_version=$(uname -r)
  os_machine=$(uname -m)
  install_package=""
  case "$os_kernel" in
  CYGWIN* | MSYS* | MINGW*)
    os_name="Windows"
    ;;
  Darwin)
    os_name=$(sw_vers -productName)       # macOS
    os_version=$(sw_vers -productVersion) # 11.1
    install_package="brew install"
    ;;
  Linux | GNU*)
    if [[ $(command -v lsb_release) ]]; then
      # 'normal' Linux distributions
      os_name=$(lsb_release -i | awk -F: '{$1=""; gsub(/^[\s\t]+/,"",$2); gsub(/[\s\t]+$/,"",$2); print $2}')    # Ubuntu/Raspbian
      os_version=$(lsb_release -r | awk -F: '{$1=""; gsub(/^[\s\t]+/,"",$2); gsub(/[\s\t]+$/,"",$2); print $2}') # 20.04
    else
      # Synology, QNAP,
      os_name="Linux"
    fi
    [[ -x /bin/apt-cyg ]] && install_package="apt-cyg install"     # Cygwin
    [[ -x /bin/dpkg ]] && install_package="dpkg -i"                # Synology
    [[ -x /opt/bin/ipkg ]] && install_package="ipkg install"       # Synology
    [[ -x /usr/sbin/pkg ]] && install_package="pkg install"        # BSD
    [[ -x /usr/bin/pacman ]] && install_package="pacman -S"        # Arch Linux
    [[ -x /usr/bin/zypper ]] && install_package="zypper install"   # Suse Linux
    [[ -x /usr/bin/emerge ]] && install_package="emerge"           # Gentoo
    [[ -x /usr/bin/yum ]] && install_package="yum install"         # RedHat RHEL/CentOS/Fedora
    [[ -x /usr/bin/apk ]] && install_package="apk add"             # Alpine
    [[ -x /usr/bin/apt-get ]] && install_package="apt-get install" # Debian
    [[ -x /usr/bin/apt ]] && install_package="apt install"         # Ubuntu
    ;;

  esac
  IO:debug "$info_icon System OS  : $os_name ($os_kernel) $os_version on $os_machine"
  IO:debug "$info_icon Package mgt: $install_package"

  # get last modified date of this script
  script_modified="??"
  [[ "$os_kernel" == "Linux" ]] && script_modified=$(stat -c %y "$script_install_path" 2>/dev/null | cut -c1-16) # generic linux
  [[ "$os_kernel" == "Darwin" ]] && script_modified=$(stat -f "%Sm" "$script_install_path" 2>/dev/null)          # for MacOS

  IO:debug "$info_icon Version  : $script_version"
  IO:debug "$info_icon Created  : $script_created"
  IO:debug "$info_icon Modified : $script_modified"

  IO:debug "$info_icon Lines    : $script_lines lines / md5: $script_hash"
  IO:debug "$info_icon User     : $USER@$HOSTNAME"

  # if run inside a git repo, detect for which remote repo it is
  if git status &>/dev/null; then
    git_repo_remote=$(git remote -v | awk '/(fetch)/ {print $2}')
    IO:debug "$info_icon git remote : $git_repo_remote"
    git_repo_root=$(git rev-parse --show-toplevel)
    IO:debug "$info_icon git folder : $git_repo_root"
  fi

  # get script version from VERSION.md file - which is automatically updated by pforret/setver
  [[ -f "$script_install_folder/VERSION.md" ]] && script_version=$(cat "$script_install_folder/VERSION.md")
  # get script version from git tag file - which is automatically updated by pforret/setver
  [[ -n "$git_repo_root" ]] && [[ -n "$(git tag &>/dev/null)" ]] && script_version=$(git tag --sort=version:refname | tail -1)
}

function Script:initialize() {
  log_file=""
  if [[ -n "${TMP_DIR:-}" ]]; then
    # clean up TMP folder after 1 day
    Os:folder "$TMP_DIR" 1
  fi
  if [[ -n "${LOG_DIR:-}" ]]; then
    # clean up LOG folder after 1 month
    Os:folder "$LOG_DIR" 30
    log_file="$LOG_DIR/$script_prefix.$execution_day.log"
    IO:debug "$config_icon log_file: $log_file"
  fi
}

function Os:tempfile() {
  local extension=${1:-txt}
  local file="${TMP_DIR:-/tmp}/$execution_day.$RANDOM.$extension"
  IO:debug "$config_icon tmp_file: $file"
  temp_files+=("$file")
  echo "$file"
}

function Os:import_env() {
  local env_files
  if [[ $(pwd) == "$script_install_folder" ]]; then
    env_files=(
      "$script_install_folder/.env"
      "$script_install_folder/.$script_prefix.env"
      "$script_install_folder/$script_prefix.env"
    )
  else
    env_files=(
      "$script_install_folder/.env"
      "$script_install_folder/.$script_prefix.env"
      "$script_install_folder/$script_prefix.env"
      "./.env"
      "./.$script_prefix.env"
      "./$script_prefix.env"
    )
  fi

  local env_file
  for env_file in "${env_files[@]}"; do
    if [[ -f "$env_file" ]]; then
      IO:debug "$config_icon Read  dotenv: [$env_file]"
      local clean_file
      clean_file=$(Os:clean_env "$env_file")
      # shellcheck disable=SC1090
      source "$clean_file" && rm "$clean_file"
    fi
  done
}

function Os:clean_env() {
  local input="$1"
  local output="$1.__.sh"
  [[ ! -f "$input" ]] && IO:die "Input file [$input] does not exist"
  IO:debug "$clean_icon Clean dotenv: [$output]"
  awk <"$input" '
      function ltrim(s) { sub(/^[ \t\r\n]+/, "", s); return s }
      function rtrim(s) { sub(/[ \t\r\n]+$/, "", s); return s }
      function trim(s) { return rtrim(ltrim(s)); }
      /=/ { # skip lines with no equation
        $0=trim($0);
        if(substr($0,1,1) != "#"){ # skip comments
          equal=index($0, "=");
          key=trim(substr($0,1,equal-1));
          val=trim(substr($0,equal+1));
          if(match(val,/^".*"$/) || match(val,/^\047.*\047$/)){
            print key "=" val
          } else {
            print key "=\"" val "\""
          }
        }
      }
  ' >"$output"
  echo "$output"
}

IO:initialize # output settings
Script:meta   # find installation folder

[[ $run_as_root == 1 ]] && [[ $UID -ne 0 ]] && IO:die "user is $USER, MUST be root to run [$script_basename]"
[[ $run_as_root == -1 ]] && [[ $UID -eq 0 ]] && IO:die "user is $USER, CANNOT be root to run [$script_basename]"

Option:initialize # set default values for flags & options
Os:import_env     # load .env, .<prefix>.env, <prefix>.env (script folder + cwd)

if [[ $sourced -eq 0 ]]; then
  Option:parse "$@" # overwrite with specified options if any
  Script:initialize # clean up folders
  Script:main       # run Script:main program
  Script:exit       # exit and clean up
else
  # just disable the trap, don't execute Script:main
  trap - INT TERM EXIT
fi
