package filesys

import "vendor:android/neuralnetworks"
import "core:strings"

import "core:os"
import "core:fmt"

PATH::string;
NEWPATH::string
o_n_mkdir::proc(o_path:string,name:string) ->(string,int)
{

    new_path := strings.join({o_path,name},"/");
    err := os.mkdir(new_path);
   if err != nil{
        return "", 1;
    }
  return new_path,0
}

InitD :: proc()->(string,int)
{
   state, stdout,stderr, err:= os.process_exec({command = {"zenity","--file-selection","--directory"}},context.allocator,);
       defer delete(stderr)

    if err != nil {
        delete(stdout)
        return "", 1
    }

    if state.exit_code != 0 {
        delete(stdout)
        return "", state.exit_code
    }
    path := strings.clone_from(strings.trim_space(string(stdout)))
    delete(stdout)

    return path, 0

}
//next make an interactive system that choses the directory tosetup the app folders.

O_MakeDir:: proc(errc:int, o_path:string)
{
    fmt.println("======>",o_path);

    if errc == 1 || o_path == ""
    {
        return
    }
        //so the folder we want to creat follows the path var and the root Directory for now is called orbit 
        //and inside it we need one folder called installed "songs"
        //we need a checker that checks of the prev folder created if not creat it!
        new_path,o_err :=o_n_mkdir(o_path,"orbit");
        fmt.println(new_path)
        if new_path == "" || o_err == 1
        {
            return
        }
            fmt.println(new_path)
        new_path,o_err =o_n_mkdir(new_path,"songs");
        if new_path == "" || o_err == 1
        {
            return
        }
    }