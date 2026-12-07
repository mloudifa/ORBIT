package filesys

import "core:path/filepath"

// The complete ORBIT folder tree, relative to the ORBIT root.
// Parents must appear before their children.
TREE :: []string {
	"Library",
	"Library/Music",
	"Library/Playlists",
	"Library/Playlists/Standard",
	"Library/Playlists/Folder-Based",
	"Library/Playlists/Mixes",
	"Data",
	"Data/Database",
	"Data/Metadata",
	"Data/History",
	"Cache",
	"Cache/Artwork",
	"Cache/Audio-Analysis",
	"Settings",
}

// Creates every folder of the ORBIT tree under root, skipping existing ones.
ensure_tree :: proc(root: string) -> bool {
	if !mkdir_if_missing(root) {
		return false
	}
	for entry in TREE {
		full, _ := filepath.join([]string{root, entry})
		ok := mkdir_if_missing(full)
		delete(full)
		if !ok {
			return false
		}
	}
	return true
}
