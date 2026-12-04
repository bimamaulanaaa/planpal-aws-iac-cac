
__env_file="${1:-.env}"
if [ -f "$__env_file" ]; then
  set -a

  . "$__env_file"
  set +a
  echo "load-env: exported variables from $__env_file"
else
  echo "load-env: $__env_file not found — copy .env.example to .env and fill it in" >&2
fi
unset __env_file
