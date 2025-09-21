# Go to the directory godot executables are stored in.
export def --env  "godot dir" [] {
  cd $env.GODOT_DIR
}

# Download a new godot version.
#
# Only shows the latest 30 releases.
# To show older ones, use the page parameter.
# 
# If 7zip is installed and available in PATH, it will unzip and rename the executable.
export def "godot get" [
    --page: int = 1      # The page to show. Page number starts at 1
    --try-extract = true # If the command should try to extract the zip and rename the main executable. 
] {
  use std/dirs

  let releases: list<any> =  http get https://api.github.com/repos/godotengine/godot-builds/releases?page=($page)
  let selected_release = $releases.name | input list --index "Select the godot version"
  if $selected_release == null {
    return
  }

  let assets = http get ($releases | get $selected_release).assets_url
  let selected_asset = $assets.name | input list --index "Select the asset"
  if $selected_asset == null {
    return
  }

  let release_name = "godot" + ($releases | get $selected_release).name
  let filename = $release_name + ".zip"
  let save_path = $env.GODOT_DIR | path join $filename

  "Temporary zip will be saved to:" | print
  $save_path | print
  "Downloading " + $release_name | print
  
  http get ($assets | get $selected_asset).browser_download_url | save --raw $save_path 
  if (which 7z | is-not-empty) and $try_extract {
    dirs add $env.GODOT_DIR
    "7z is installed. Extracting zip..." | print
    let before = ls | get name

    run-external "7z" "x" $save_path

    let after = ls | get name

    let diff = $after | where $it not-in $before

    let to_remove = $diff | find "console"
    if ($to_remove | is-not-empty) {
      rm $to_remove.0
    }

    rm $save_path

    let to_rename = ($diff | find --invert "console").0
    let extension = ($to_rename | path parse).extension
    mv $to_rename (($env.GODOT_DIR | path join $release_name) + "." + $extension)
    dirs drop
  } else {
    "You will have to manually extract and rename the main godot executable" | print
    "Tip: run `godot dir` to get to the directory the zip was saved in." | print
  }

}

# List all godot version installed.
export def "godot list" []: nothing -> list {  
  ls $env.GODOT_DIR | sort-by --reverse  modified |where type == file| get name 
}

# Select a godot version.
#
# Will return a path to the executable or null
export def "godot select" []: [
    nothing -> string
    nothing -> nothing
  ] {
  let godot_exes = godot list
  let selected_exe = $godot_exes | each {|e| $e | path basename} | input list --index
  if $selected_exe == null {
    return null
  } else {
    return ($godot_exes | get $selected_exe)
  }
}

# Run godot with custom parameters.
#
# Example: godot run --import --headless
export def --wrapped "godot run" [...rest] {
  let selected = godot select
  if $selected == null {
    return
  }
  run-external $selected ...$rest
}

# Remove a godot version.
#
# This will delete a selected godot version.
# Will ask for confirmation.
export def "godot remove" [] {
  let selected = godot select
  if $selected == null {
    return
  }
  rm -i $selected
}

# Run a headless import.
# Equivalent to: godot run --headless --import 
export def "godot import" [] {
  godot run --headless --import
}

# Run the godot editor.
# Equivalent to: godot run --editor 
export def "godot editor" [] {
  godot run --editor
}

