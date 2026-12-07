package main

import "core:fmt"
import "core:os"
import "core:path/filepath"
import "./ORBIT/filesys"
import "./ORBIT/library"

ORBIT_FOLDER :: "ORBIT"

usage :: proc() {
	fmt.eprintln("ORBIT")
	fmt.eprintln("  --root <path>   ORBIT root folder (overrides the saved setting)")
	fmt.eprintln("On first launch ORBIT asks where to create its folder (folder dialog).")
}

// Finds the ORBIT root: --root flag > saved config > folder picker.
// The returned string is owned by the caller.
resolve_root :: proc() -> (string, bool) {
	if root, ok := filesys.parse_root_flag(os.args); ok {
		filesys.save_root(root)
		return root, true
	}
	if root, ok := filesys.load_root(); ok {
		return root, true
	}
	picked, ok := filesys.pick_folder()
	if !ok {
		return "", false
	}
	defer delete(picked)
	root, _ := filepath.join([]string{picked, ORBIT_FOLDER})
	filesys.save_root(root)
	return root, true
}

main :: proc() {
	root, ok := resolve_root()
	if !ok {
		usage()
		os.exit(1)
	}
	defer delete(root)

	fmt.println("ORBIT root:", root)
	if !filesys.ensure_tree(root) {
		fmt.eprintln("failed to create the ORBIT folder structure at", root)
		os.exit(1)
	}

	// One ORBIT instance per root: the lock lives in Settings/orbit.lock.
	lock, locked := filesys.acquire_lock(root)
	if !locked {
		fmt.eprintln("ORBIT is already running for this folder, or a stale lock exists.")
		fmt.eprintln("If no ORBIT instance is open, delete Settings/orbit.lock inside the ORBIT folder.")
		os.exit(1)
	}
	defer filesys.release_lock(&lock)

	// Scan Library/Music and refresh the database on every launch.
	lib, scan_ok := library.scan(root)
	defer library.library_destroy(&lib)
	if !scan_ok {
		fmt.eprintln("failed to scan the music folder")
		os.exit(1)
	}
	if !library.save_library(root, lib) {
		fmt.eprintln("failed to write the library database")
		os.exit(1)
	}
	fmt.printfln("folder structure ready: %d songs, %d folder playlists", len(lib.songs), len(lib.playlists))
	if !lib.scan_complete {
		fmt.eprintln("warning: the scan is incomplete (some folders could not be read)")
	}
}
