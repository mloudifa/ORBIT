package filesys

import "core:os"
import "core:path/filepath"
import "core:strings"

// Bootstrap config that remembers where the ORBIT root lives.
// It has to live outside the ORBIT folder itself: we need it before we know the root.
CONFIG_FILE :: "root.cfg"

// Returns the folder that stores ORBIT's bootstrap config.
// Windows: %APPDATA%\ORBIT
config_dir :: proc() -> (string, bool) {
	base := os.get_env("APPDATA", context.allocator)
	if base == "" {
		return "", false
	}
	defer delete(base)
	dir, _ := filepath.join([]string{base, "ORBIT"})
	return dir, true
}

// Returns the full path of the config file.
config_file :: proc() -> (string, bool) {
	dir, ok := config_dir()
	if !ok {
		return "", false
	}
	defer delete(dir)
	file, _ := filepath.join([]string{dir, CONFIG_FILE})
	return file, true
}

// Reads the saved ORBIT root. Returns false when it is missing or empty.
// The returned string is owned by the caller.
load_root :: proc() -> (string, bool) {
	file, ok := config_file()
	if !ok {
		return "", false
	}
	defer delete(file)

	data, read_err := os.read_entire_file(file, context.allocator)
	if read_err != nil {
		return "", false
	}
	defer delete(data)

	root := strings.trim_space(string(data))
	if root == "" {
		return "", false
	}
	return strings.clone(root), true
}

// Writes the ORBIT root to the config file, creating its folder if needed.
save_root :: proc(root: string) -> bool {
	dir, ok := config_dir()
	if !ok {
		return false
	}
	defer delete(dir)
	if !mkdir_if_missing(dir) {
		return false
	}
	file, ok2 := filepath.join([]string{dir, CONFIG_FILE})
	if ok2 != nil {
		return false
	}
	defer delete(file)
	return os.write_entire_file(file, root) == nil
}
