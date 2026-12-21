package main

import (
	"fmt"
	"net/http"
	"os"
)

func main() {
	http.HandleFunc("/", func(w http.ResponseWriter, r *http.Request) {
		hostname, _ := os.Hostname()
		fmt.Fprintf(w, "Hello from UBI Micro! I am container %s\n", hostname)
	})
	fmt.Println("Serving on port 8000 ...")
	if err := http.ListenAndServe(":8000", nil); err != nil {
		fmt.Println("Server failed:", err)
		os.Exit(1)
	}
}
