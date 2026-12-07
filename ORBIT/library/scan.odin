package library

import "core:fmt"
import "core:os"
import "core:path/filepath"
import "core:sort"
import "core:strings"

// File extensions the scanner treats as songs (lowercase, with the dot).
AUDIO_EXTS :: []string {
	".mp3",
	".wav",
	".ogg",
	".flac",
	".m4a",
	".aac",
	".opus",
}

@(private)
is_audio_ext :: proc(ext: string) -> bool {
	for audio in AUDIO_EXTS {
		if ext == audio {
			return true
		}
	}
	return false
}

// Walks <root>/Library/Music and builds the library:
// every folder with audio files becomes a folder-based playlist (exact contents).
// Unreadable folders are reported and skipped. Fails only when Music itself is unreadable.
scan :: proc(root: string) -> (lib: Library, ok: bool) {
	music_root, _ := filepath.join([]string{root, "Library/Music"})
	defer delete(music_root)

	w := os.walker_create_path(music_root)
	defer os.walker_destroy(&w)

	lib.scan_complete = true

	// folder path -> index in lib.playlists
	playlist_index := make(map[string]int)
	defer delete(playlist_index)

	for info in os.walker_walk(&w) {
		if info.type != .Regular {
			continue
		}

		ext := strings.to_lower(filepath.ext(info.name), context.allocator)
		if !is_audio_ext(ext) {
			delete(ext)
			continue
		}
		defer delete(ext)

		rel, rel_err := filepath.rel(root, info.fullpath)
		if rel_err != .None {
			continue
		}
		// A newline cannot be stored in the line-based .orbit format.
		if strings.contains_any(rel, "\r\n") {
			fmt.eprintln("warning: skipping file with a newline in its name")
			delete(rel)
			continue
		}
		defer delete(rel)

		dir := filepath.dir(info.fullpath)
		idx, found := playlist_index[dir]
		if !found {
			dir_rel, dir_err := filepath.rel(root, dir)
			if dir_err != .None {
				continue
			}
			name: string
			if dir == music_root {
				name = strings.clone("Music")
			} else {
				name = strings.clone(filepath.base(dir))
			}
			append(&lib.playlists, Playlist{name = name, path = dir_rel})
			idx = len(lib.playlists) - 1
			// The map key shares memory with the playlist path; the playlist owns it.
			playlist_index[lib.playlists[idx].path] = idx
		}

		append(&lib.playlists[idx].songs, strings.clone(rel))
		append(&lib.songs, Song {
			path  = strings.clone(rel),
			title = strings.clone(filepath.stem(info.name)),
			ext   = strings.clone(ext[1:]),
			size  = f64(info.size) / (1024 * 1024),
		})
	}

	if path, err := os.walker_error(&w); err != nil {
		fmt.eprintfln("warning: could not read %s: %v", path, err)
		lib.scan_complete = false
		if path == music_root {
			return lib, false
		}
	}

	// Deterministic output, independent of the file system's iteration order.
	sort.quick_sort_proc(lib.songs[:], proc(a, b: Song) -> int {
		return strings.compare(a.path, b.path)
	})
	sort.quick_sort_proc(lib.playlists[:], proc(a, b: Playlist) -> int {
		return strings.compare(a.path, b.path)
	})
	for &playlist in lib.playlists {
		sort.quick_sort_proc(playlist.songs[:], proc(a, b: string) -> int {
			return strings.compare(a, b)
		})
	}

	return lib, true
}
