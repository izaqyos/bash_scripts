#!/bin/bash

# Function to search for a pattern in a file and highlight matches
search_in_file() {
  local file="$1"
  local pattern="$2"
  local context="$3"

  # Get terminal escape sequences for bold and red using tput
  bold=$(tput bold)
  red=$(tput setaf 1)
  reset=$(tput sgr0)

  # Use grep to find matches and line numbers
  matches=$(grep -n "$pattern" "$file")

  if [[ -n "$matches" ]]; then
    echo "  File: $file"

    while IFS=: read -r line_number line; do
      echo "  Line Number: $line_number"

      if (( context > 0 )); then
        echo "  Context:"
        start=$(( line_number - context ))
        end=$(( line_number + context ))

        # Print lines before the match
        if (( start >= 1 )); then
          sed -n "${start},$(( line_number - 1 ))p" "$file" | awk -v start="$start" '{printf "    %4d     %s\n", start++, $0}'
        fi

        # Highlight the match within the line
        highlighted_line=$(echo "$line" | sed -E "s/($pattern)/${bold}${red}\1${reset}/g")

        # Print the matching line with highlighting
        echo "    $line_number  >  $highlighted_line"

        # Print lines after the match
        if (( end > line_number )); then
          sed -n "$(( line_number + 1 )),${end}p" "$file" | awk -v start="$(( line_number + 1 ))" '{printf "    %4d     %s\n", start++, $0}'
        fi
      else
        # Highlight the match within the line
        highlighted_line=$(echo "$line" | sed -E "s/($pattern)/${bold}${red}\1${reset}/g")

        # Print the matching line with highlighting
        echo "$file:$line_number: $highlighted_line"
      fi
      echo "--------------------"
    done <<< "$matches"
  fi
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

  echo "Searching in $repo_name ($remote_url)..."

  # Use find and grep for faster searching and progress indication
  find "$local_path" -type f -not -path "*/.git/*" -print0 |
    while IFS= read -r -d $'\0' file; do
      #echo "Processing: $file" # Progress indicator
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
