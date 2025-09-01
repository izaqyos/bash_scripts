#!/bin/bash

# Function to search for a pattern in a file and highlight matches
search_in_file() {
  local file="$1"
  local pattern="$2"
  local context="$3"
  local line_number=1
  #
  # Get terminal escape sequences for bold and red using tput
  bold=$(tput bold)
  red=$(tput setaf 1)
  reset=$(tput sgr0)

  while IFS= read -r line; do
    if [[ "$line" =~ $pattern ]]; then
      echo "  File: $file"
      echo "  Line Number: $line_number"
      echo "  Context: $context"

      if (( context > 0 )); then
        echo "  Context:"
        start=$(( line_number - context ))
        end=$(( line_number + context ))

        # Print lines before the match
        echo "Printing lines before match starting from line $start..."
        if (( start >= 1 )); then
          sed -n "${start},$(( line_number - 1 ))p" "$file" | awk -v start="$start" '{printf "    %4d     %s\n", start++, $0}'
        fi

        # Highlight the match within the line
        highlighted_line=$(echo "$line" | sed -E "s/($pattern)/\x1b[1;31m\1\x1b[0m/g")
        #highlighted_line=$(echo "$line" | sed -E "s/($pattern)/${bold}${red}\1${reset}/g")

        # Print the matching line with highlighting
        echo "    $line_number  >  $highlighted_line"

        # Print lines after the match
        echo "Printing lines after match ending at line $end..."
        if (( end > line_number )); then
          sed -n "$(( line_number + 1 )),${end}p" "$file" | awk -v start="$(( line_number + 1 ))" '{printf "    %4d     %s\n", start++, $0}'
        fi
      else
        # Highlight the match within the line
        highlighted_line=$(echo "$line" | sed -E "s/($pattern)/\x1b[1;31m\1\x1b[0m/g")
        #highlighted_line=$(echo "$line" | sed -E "s/($pattern)/${bold}${red}\1${reset}/g")

        # Print the matching line with highlighting
        echo "$file:$line_number: $highlighted_line"
      fi
      echo "--------------------"
    fi
    line_number=$(( line_number + 1 ))
  done < "$file"
}

# Function to search for a pattern in a repository
search_in_repo() {
  local repo_name="$1"
  local local_path="$2"
  local pattern="$3"
  local context="$4"

  if [ ! -d "$local_path" ]; then
    echo "Warning: Local path for $repo_name does not exist: $local_path"
    return
  fi

  # Check if the path is a git repository
  if ! git -C "$local_path" rev-parse --is-inside-work-tree &> /dev/null; then
    echo "Error: $local_path is not a valid Git repository."
    return
  fi

  # Get the remote URL using git remote
  remote_url=$(git -C "$local_path" config --get remote.origin.url)

  echo "Searching Match in $repo_name ($remote_url):"
  # Find all files in the repository (excluding .git directory)
  find "$local_path" -type f -not -path "*/.git/*" | while read -r file; do
    search_in_file "$file" "$pattern" "$context"
  done
}

# Main script

# Parse command-line arguments
pattern="$1"
context="$2"

while [[ $# -gt 0 ]]; do
  case "$1" in
    -c|--context)
      context="$2"
      shift 2
      ;;
    *)
      if [[ -z "$pattern" ]]; then
        pattern="$1"
      fi
      shift
      ;;
  esac
done

# Check if a pattern is provided
if [[ -z "$pattern" ]]; then
  echo "Usage: $0 <pattern> [-c|--context <number>]"
  exit 1
fi

# Repository data
repo_data=(
  "example-repo, https://git.example.com/org/example-repo, $HOME/git/example-repo"
  "example-repo, https://git.example.com/org/example-repo, $HOME/git/example-repo"
  "example-repo, https://git.example.com/org/example-repo, $HOME/git/example-repo"
  "example-repo, https://git.example.com/org/example-repo, $HOME/git/example-repo"
  "example-repo, https://git.example.com/org/example-repo, $HOME/git/example-repo"
  "example-repo, https://git.example.com/org/example-repo, $HOME/git/example-repo"
  "example-repo, https://git.example.com/org/example-repo, $HOME/git/example-repo"
  "example-repo, https://git.example.com/org/example-repo, $HOME/git/example-repo"
  "example-repo, https://git.example.com/org/example-repo, $HOME/git/example-repo"
  "example-repo, https://git.example.com/org/example-repo, $HOME/git/example-repo"
  "example-repo, https://git.example.com/org/example-repo, $HOME/git/example-repo"
)

# Iterate through the repositories and search for the pattern
for repo_entry in "${repo_data[@]}"; do
  IFS=', ' read -r repo_name _ local_path <<< "$repo_entry"
  search_in_repo "$repo_name" "$local_path" "$pattern" "$context"
done
