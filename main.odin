package main


import "core:fmt"
import rl "vendor:raylib"
import "./ORBIT/filesys"

main :: proc()
{
        //creating the file system first by commands so everything will be done in the terminal for now.
       o_path,err := filesys.InitD();
       fmt.println(">>",o_path);
       filesys.O_MakeDir(err,o_path)
}