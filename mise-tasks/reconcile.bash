#!/usr/bin/env bash
#MISE description="Compare declared role packages with installed packages"
#MISE quiet=true

exec /usr/bin/env ruby lib/reconcile.rb "$@"
