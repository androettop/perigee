#!/usr/bin/env bash
# icons.sh <folder> <accent rrggbb>: draws the folder and file icons of the file manager.
# Every other icon is Adwaita's.
set -eu
name=$(basename "$1") accent="#$2" gray="#8d8b82"
mkdir -p "$1/places" "$1/mimetypes"
cd "$1"

{
  printf '[Icon Theme]\nName=%s\nInherits=Adwaita\nDirectories=places,mimetypes\n' "$name"
  printf '\n[%s]\nSize=64\nMinSize=16\nMaxSize=512\nType=Scalable\nContext=%s\n' places Places mimetypes MimeTypes
} > index.theme

# Drawn around 0,0, about 20 units wide
declare -A glyph=(
  [none]=""
  [text]="M-9-7H9M-9 0H9M-9 7H2"
  [code]="M-5-7l-6 7 6 7M5-7l6 7-6 7"
  [shell]="M-9-7l7 7-7 7M1 8h9"
  [image]="M-10 8l7-9 5 6 3-3 5 6zM3-9h4v4H3z"
  [music]="M-4 6V-7L8-9V4M-4 6h-5v4h5zM8 4H3v4h5z"
  [video]="M-6-9L9 0-6 9z"
  [download]="M0-10V4M-6-2l6 6 6-6M-9 9H9"
  [archive]="M-9-8H9V9H-9zM-9-2H9M-2 3h4"
  [table]="M-10-8h20V8h-20zM-10 0h20M-2-8V8"
  [slides]="M-10-9h20V4h-20zM0 4v5M-6 9H6"
  [drawing]="M-9 9l2-6L4-9l5 5L-3 7z"
  [font]="M-8 9L0-9 8 9M-5 3H5"
  [lock]="M-8-1H8V9H-8zM-5-1v-4a5 5 0 0 1 10 0v4"
  [share]="M-9-2h5v5h-5zM4-9h5v5H4zM4 4h5v5H4zM-4-1l8-5M-4 2l8 4"
  [network]="M-9 0a9 9 0 1 0 18 0a9 9 0 1 0-18 0zM-9 0H9M0-9V9"
  [home]="M-10 0L0-9 10 0M-7-2V9H7V-2"
  [desktop]="M-10-8h20V5h-20zM-5 9H5"
  [bin]="M-7-4L-5 10H5L7-4zM-10-4h20M-3-4v-5h6v5"
)
svg() { printf '<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" fill="none" stroke="%s" stroke-width="3">%s</svg>\n' "$accent" "$1"; }

# folder|file <glyph> <icon name>...
folder() {
  local g=${glyph[$1]} n; shift
  for n; do
    svg "<path d=\"M6 11h20l6 7h26v36H6z\" fill=\"$accent\" fill-opacity=\".22\"/><path d=\"$g\" transform=\"translate(32 36)\"/>" > "places/$n.svg"
  done
}
file() {
  local g=${glyph[$1]} n; shift
  for n; do
    svg "<path d=\"M12 5h27l13 13v41H12zM39 5v13h13\" stroke=\"$gray\" fill=\"$gray\" fill-opacity=\".12\"/><path d=\"$g\" transform=\"translate(32 38)\"/>" > "mimetypes/$n.svg"
  done
}

folder none     folder folder-drag-accept
folder text     folder-documents
folder download folder-download
folder music    folder-music
folder image    folder-pictures
folder video    folder-videos
folder code     folder-projects
folder share    folder-publicshare
folder drawing  folder-templates
folder network  folder-remote network-server network-workgroup
folder home     user-home
folder desktop  user-desktop
folder bin      user-trash

file text    text-x-generic text-x-preview text-x-readme x-office-document application-pdf
file none    application-octet-stream application-x-generic unknown
file code    text-html text-x-source application-json application-xml text-css application-javascript text-x-python text-x-lua
file shell   text-x-script application-x-executable application-x-shellscript application-x-sharedlib
file image   image-x-generic
file music   audio-x-generic
file video   video-x-generic
file archive package-x-generic application-x-cd-image application-vnd.efi.iso
file table   x-office-spreadsheet
file slides  x-office-presentation
file drawing x-office-drawing
file font    font-x-generic
file lock    application-certificate application-pgp-keys
