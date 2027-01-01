#!/bin/bash
# Runs offline. Only --local reads the current user's Claude Desktop cache.
set -eu
umask 077
export PATH=/usr/bin:/bin
unset PERL5LIB PERL5OPT PERLLIB
cd -- "$(dirname "$0")"
if [ "$#" -gt 1 ] || { [ "$#" -eq 1 ] && [ "$1" != "--local" ]; }; then
  echo 'Usage: /bin/bash validate.sh [--local]' >&2
  exit 2
fi
echo "Claude privacy review 0.2.0-rc2 | $(uname -s) $(uname -m)"
if [ "$(uname -s)" = Darwin ]; then /usr/bin/sw_vers -productVersion; fi
if [ ! -x /usr/bin/perl ]; then echo "Missing system Perl. Inconclusive."; exit 2; fi
/usr/bin/perl -e 'print "Perl $^V\n"'
shasum -a 256 -c SHA256SUMS
/bin/bash -n check.sh
/usr/bin/perl -c check.pl
tmp=$(mktemp -d "${TMPDIR:-/tmp}/pmcheck.XXXXXXXX")
trap 'rm -rf -- "$tmp"' EXIT
base="$tmp/Library/Application Support/Claude/Cache/Cache_Data"
mkdir -p "$base"
file="$base/0123456789abcdef_0"
run_test() {
  result=0
  output=$(HOME="$tmp" /bin/bash ./check.sh 2>&1) || result=$?
  if [ "$result" -ne "$1" ] || [[ "$output" != *"$2"* ]] || [[ "$output" == *PRIVATE* ]]; then
    echo "FAIL on synthetic case $3. No cache content displayed." >&2
    exit 1
  fi
  echo "PASS $3"
}
run_test 2 'Inconclusive' 'empty folder'
printf '%s' 'https://s-cdn.anthropic.com/images/11.gif?t=New+session+-+Claude&ui=PRIVATE' > "$file"
run_test 0 'title: generic' 'generic title'
printf '%s' 'https://s-cdn.anthropic.com/images/12.gif?t=PRIVATE&u=https%3A%2F%2Fclaude.ai%2Fchat%2FPRIVATE' > "$file"
run_test 0 'title: unclassified | chat path: yes' 'unfamiliar title and redaction'
printf '%s' 'PRIVATE' > "$file"
run_test 0 'matches: 0' 'no match'
ln -s "$file" "$base/0123456789abcdef_1" 
ln -s "$file" "$base/abcdef0123456789_0"
run_test 2 'Read: 1 | Skipped: 1' 'symlink and filename filters'
cache="${base%/Cache_Data}"
mv "$cache" "$cache.noindex"
ln -s Cache.noindex "$cache"
rm "$cache.noindex/Cache_Data/abcdef0123456789_0"
run_test 0 'Read: 1 | Skipped: 0' 'relative Cache.noindex link'
mv "$cache.noindex" "$cache.other"
ln -s Cache.other "$cache.noindex"
run_test 2 'Inconclusive' 'reject chained cache link'
echo 'PASS offline validation'
if [ "${1:-}" = --local ]; then
  echo 'Running the read-only local check. Keep output private.'
  /bin/bash ./check.sh
else
  echo 'No real cache inspected.'
fi
