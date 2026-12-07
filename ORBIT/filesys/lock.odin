package filesys

import "core:fmt"
import "core:os"
import "core:path/filepath"
import "core:strconv"
import "core:strings"

LOCK_FILE :: "orbit.lock"

/* An exclusive lock on one ORBIT root, so two instances never write to the
same library at the same time. Lives in <root>/Settings/orbit.lock.*/
Lock :: struct {
	file: ^os.File,
	path: string, // owned by the lock
}

@(private)
pid_alive :: proc(pid: int) -> bool {
	pids, err := os.process_list(context.allocator)
	if err != nil {
		// Cannot check: assume alive so we never delete a valid lock.
		return true
	}
	defer delete(pids)
	for p in pids {
		if p == pid {
			return true
		}
	}
	return false
}

// A lock is stale when its file is readable, holds a pid, and that process is gone.
// A reused pid can make a stale lock look alive; then the user deletes the file.
@(private)
lock_is_stale :: proc(path: string) -> bool {
	data, err := os.read_entire_file(path, context.allocator)
	if err != nil {
		return false
	}
	defer delete(data)

	pid, _ := strconv.parse_int(strings.trim_space(string(data)))
	if pid <= 0 {
		return false
	}
	return !pid_alive(pid)
}

// Takes the per-root lock. On failure the caller should exit: either another
// ORBIT instance is running or the lock file needs manual deletion.
acquire_lock :: proc(root: string) -> (lock: Lock, ok: bool) {
	path, _ := filepath.join([]string{root, "Settings", LOCK_FILE})

	// Two attempts: the second only when the existing lock is stale.
	for attempt := 0; attempt < 2; attempt += 1 {
		file, err := os.open(path, {.Create, .Excl, .Write})
		if err == nil {
			pid := fmt.aprintf("%d\n", os.get_pid())
			defer delete(pid)
			os.write(file, transmute([]byte)pid)
			return Lock{file = file, path = path}, true
		}

		// Removing a stale lock is racy if two instances start at once;
		// the loser simply sees a fresh lock on its retry and gives up.
		if !lock_is_stale(path) {
			break
		}
		os.remove(path)
	}

	delete(path)
	return {}, false
}

// Releases the lock: closes the handle and removes the file.
release_lock :: proc(lock: ^Lock) {
	if lock.file != nil {
		os.close(lock.file)
		lock.file = nil
	}
	os.remove(lock.path)
	delete(lock.path)
	lock.path = ""
}
