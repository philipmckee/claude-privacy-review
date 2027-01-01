#!/bin/bash
set -eu
export PATH=/usr/bin:/bin
unset PERL5OPT PERL5LIB PERLLIB
cd -- "$(dirname "$0")"
if [ ! -x /usr/bin/perl ]; then
  echo 'System Perl unavailable. No check performed.' >&2
  exit 2
fi
exec /usr/bin/perl ./check.pl "$@"
