package filesys

import "core:os"
import "core:strings"

// Creates the directory only when it does not already exist.
// Returns true when the directory exists afterwards.
mkdir_if_missing :: proc(path: string) -> bool {
	if os.is_dir(path) {
		return true
	}
	if err := os.mkdir(path); err != nil {
		return false
	}
	return true
}

//a basic to_lower function
@(private)
ascii_lower :: proc(c: u8) -> u8 {
	if c >= 'A' && c <= 'Z' {
		return c + ('a' - 'A')
	}
	return c
}

//Compares two paths and  handling Windows messedup directory separator! :D
path_equal :: proc(a, b: string) -> bool {
	aa := strings.trim_right(a, `/\`)
	bb := strings.trim_right(b, `/\`)
	if len(aa) != len(bb) {
		return false
	}
	for i := 0; i < len(aa); i += 1 {
		ca := aa[i]
		cb := bb[i]
		if ca == '\\' {
			ca = '/'
		}
		if cb == '\\' {
			cb = '/'
		}
		ca = ascii_lower(ca)
		cb = ascii_lower(cb)
		if ca != cb {
			return false
		}
	}
	return true
}

