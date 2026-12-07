package filesys

import "core:os"
import "core:strings"

ROOT_FLAG :: "--root"

// parsing '--root <path>' and returning the new path
parse_root_flag :: proc(args: []string) -> (string, bool) {
	for i := 1; i < len(args); i += 1 {
		if args[i] == ROOT_FLAG && i + 1 < len(args) {
			return strings.clone(args[i + 1]), true
		}
	}
	return "", false
}


// popup the nativ winows folder picker for a better gui path picker.
pick_folder :: proc() -> (string, bool) {
	script := "Add-Type -AssemblyName System.Windows.Forms; " +
		"$d = New-Object System.Windows.Forms.FolderBrowserDialog; " +
		"$d.Description = 'Choose where ORBIT will create its folder'; " +
		"if ($d.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) { Write-Output $d.SelectedPath }"
	cmd := []string{"powershell", "-NoProfile", "-STA", "-Command", script}

	state, stdout, stderr, err := os.process_exec({command = cmd}, context.allocator)
	if err != nil {
		delete(stdout)
		delete(stderr)
		return "", false
	}
	defer delete(stdout)
	defer delete(stderr)

	if state.exit_code != 0 {
		return "", false
	}
	path := strings.trim_space(string(stdout))
	if path == "" {
		return "", false
	}
	return strings.clone(path), true
}
