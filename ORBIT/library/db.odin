package library

import "core:fmt"
import "core:os"
import "core:path/filepath"
import "core:strconv"
import "core:strings"

// The library database lives in <root>/Data/Database/library.orbit.
DB_FILE :: "library.orbit"
DB_VERSION :: 1

Song :: struct {
	path:  string, // relative to the ORBIT root
	title: string,
	ext:   string, // lowercase, without the dot, e.g. "mp3"
	size:  f64,    // megabytes
}

Playlist :: struct {
	name:  string,
	path:  string, // folder path relative to the ORBIT root
	songs: [dynamic]string, // song paths, matching Song.path
}

Library :: struct {
	songs:         [dynamic]Song,
	playlists:     [dynamic]Playlist,
	scan_complete: bool, // false when some folders could not be read
}

// Frees everything the library owns and resets it.
library_destroy :: proc(lib: ^Library) {
	for &song in lib.songs {
		delete(song.path)
		delete(song.title)
		delete(song.ext)
	}
	delete(lib.songs)
	for &playlist in lib.playlists {
		delete(playlist.name)
		delete(playlist.path)
		for song_path in playlist.songs {
			delete(song_path)
		}
		delete(playlist.songs)
	}
	delete(lib.playlists)
	lib^ = {}
}

// Returns the path of the database file. The caller owns the string.
db_path :: proc(root: string) -> string {
	path, _ := filepath.join([]string{root, "Data/Database", DB_FILE})
	return path
}

// Serializes the library into the .orbit text format. The caller owns the string.
library_serialize :: proc(lib: Library) -> string {
	sb := strings.builder_make()
	fmt.sbprintln(&sb, "# ORBIT library database")
	fmt.sbprintf(&sb, "version=%d\n", DB_VERSION)
	fmt.sbprintf(&sb, "scan=%s\n", lib.scan_complete ? "complete" : "partial")

	for song in lib.songs {
		fmt.sbprintln(&sb, "")
		fmt.sbprintln(&sb, "[song]")
		fmt.sbprintf(&sb, "path=%s\n", song.path)
		fmt.sbprintf(&sb, "title=%s\n", song.title)
		fmt.sbprintf(&sb, "ext=%s\n", song.ext)
		fmt.sbprintf(&sb, "size=%.2f\n", song.size)
	}

	for playlist in lib.playlists {
		fmt.sbprintln(&sb, "")
		fmt.sbprintln(&sb, "[playlist]")
		fmt.sbprintf(&sb, "name=%s\n", playlist.name)
		fmt.sbprintf(&sb, "path=%s\n", playlist.path)
		for song_path in playlist.songs {
			fmt.sbprintf(&sb, "song=%s\n", song_path)
		}
	}

	return strings.to_string(sb)
}

@(private)
Section :: enum {
	None,
	Song,
	Playlist,
}

// Replaces a string field, freeing the old value.
@(private)
set_field :: proc(dst: ^string, value: string) {
	delete(dst^)
	dst^ = strings.clone(value)
}

// Appends the section being parsed (if complete) to the library and resets it.
@(private)
commit_section :: proc(section: Section, lib: ^Library, song: ^Song, playlist: ^Playlist) {
	switch section {
	case .Song:
		if song.path != "" {
			append(&lib.songs, song^)
			song^ = {}
		} else {
			delete(song.title)
			delete(song.ext)
			song^ = {}
		}
	case .Playlist:
		if playlist.path != "" {
			append(&lib.playlists, playlist^)
			playlist^ = {}
		} else {
			delete(playlist.name)
			for song_path in playlist.songs {
				delete(song_path)
			}
			delete(playlist.songs)
			playlist^ = {}
		}
	case .None:
	}
}

// Parses the .orbit text format. Returns false when the version is missing or unknown.
// Unknown keys, blank lines and malformed lines are skipped.
library_parse :: proc(data: string) -> (lib: Library, ok: bool) {
	section: Section
	song: Song
	playlist: Playlist
	version: int

	lines := strings.split(data, "\n")
	defer delete(lines)

	for raw in lines {
		line := strings.trim_suffix(raw, "\r")
		if line == "" || line[0] == '#' {
			continue
		}

		if line[0] == '[' {
			commit_section(section, &lib, &song, &playlist)
			switch line {
			case "[song]":
				section = .Song
			case "[playlist]":
				section = .Playlist
			case:
				section = .None
			}
			continue
		}

		key, _, value := strings.partition(line, "=")
		if key == "" {
			continue
		}

		switch section {
		case .None:
			if key == "version" {
				version, _ = strconv.parse_int(value)
			}
			if key == "scan" {
				lib.scan_complete = value == "complete"
			}
		case .Song:
			switch key {
			case "path":
				set_field(&song.path, value)
			case "title":
				set_field(&song.title, value)
			case "ext":
				set_field(&song.ext, value)
			case "size":
				song.size = strconv.parse_f64(value) or_else 0
			}
		case .Playlist:
			switch key {
			case "name":
				set_field(&playlist.name, value)
			case "path":
				set_field(&playlist.path, value)
			case "song":
				append(&playlist.songs, strings.clone(value))
			}
		}
	}
	commit_section(section, &lib, &song, &playlist)

	return lib, version == DB_VERSION
}

// Reads and parses the database. False when it is missing, unreadable or incompatible.
load_library :: proc(root: string) -> (Library, bool) {
	path := db_path(root)
	defer delete(path)

	data, err := os.read_entire_file(path, context.allocator)
	if err != nil {
		return {}, false
	}
	defer delete(data)

	lib, ok := library_parse(string(data))
	if !ok {
		library_destroy(&lib)
		return {}, false
	}
	return lib, true
}

// Writes the database atomically (temp file, then rename). False on any failure.
save_library :: proc(root: string, lib: Library) -> bool {
	path := db_path(root)
	defer delete(path)

	data := library_serialize(lib)
	defer delete(data)

	tmp := fmt.aprintf("%s.%d.tmp", path, os.get_pid())
	defer delete(tmp)

	if os.write_entire_file(tmp, data) != nil {
		return false
	}
	if os.rename(tmp, path) != nil {
		return false
	}
	return true
}
