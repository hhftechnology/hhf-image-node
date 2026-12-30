package main
import ("fmt"; "os"; "os/exec"; "syscall")
const node="/usr/local/bin/node"
const pnpm="/usr/local/lib/pnpm/bin/pnpm.cjs"
func fail(message string) {fmt.Fprintln(os.Stderr,message);os.Exit(1)}
func run(path string,args ...string) {
 if err:=syscall.Exec(path,append([]string{path},args...),os.Environ());err!=nil {fail("could not execute application")}
}
func present(path string) bool {
 info,err:=os.Stat(path);if os.IsNotExist(err){return false};if err!=nil||!info.Mode().IsRegular(){fail("application file is inaccessible or not regular")};return true
}
func main() {
 if len(os.Args)>1 {switch os.Args[1] {case "node":run(node,os.Args[2:]...);case "pnpm":run(node,append([]string{pnpm},os.Args[2:]...)...);default:fail("expected node or pnpm")}}
 if err:=os.Chdir("/node/var");err!=nil{fail("could not access /node/var")}
 if present("main.js"){run(node,"main.js")}
 if present("package.json"){
  if !present("pnpm-lock.yaml"){fail("package.json requires pnpm-lock.yaml")}
  command:=exec.Command(node,pnpm,"install","--frozen-lockfile","--ignore-scripts","--store-dir=/node/run")
  command.Stdout=os.Stdout;command.Stderr=os.Stderr
  if command.Run()!=nil{fail("pnpm frozen install failed")}
  run(node,pnpm,"--config.shell-emulator=true","start")
 }
 fail("no main.js or package.json found in /node/var")
}
