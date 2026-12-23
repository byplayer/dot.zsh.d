# Add the key only when the agent does not have it yet. Listing the keys is
# much faster than ssh-add <file>, which reads and decrypts the private key.
() {
  local key=$HOME/.ssh/id_rsa
  [[ -f $key ]] || return 0

  local -a pub
  [[ -r $key.pub ]] && pub=(${=$(<$key.pub)})
  # $pub[2] is the base64 key body
  if [[ -n $pub[2] && "$(ssh-add -L 2>/dev/null)" == *" $pub[2]"* ]]; then
    return 0
  fi
  ssh-add $key > /dev/null 2>&1
}
