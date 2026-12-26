// The same small jobs, built once for macOS and once for Linux, to compare
// a Mac program under Scion with the plain speed of the processor.
package main

import (
	"crypto/sha256"
	"fmt"
	"math"
	"os"
	"runtime"
	"sort"
	"strconv"
	"sync"
	"time"
)

func fib(n int) int {
	if n < 2 {
		return n
	}
	return fib(n-1) + fib(n-2)
}

func timed(name string, f func()) {
	t := time.Now()
	f()
	fmt.Printf("SPEED %s %.0f ms\n", name, float64(time.Since(t).Microseconds())/1000)
}

func main() {
	small := len(os.Args) > 1 && os.Args[1] != "1" // the virtual computer is slow
	pick := func(big, little int) int {
		if small {
			return little
		}
		return big
	}
	fmt.Printf("HELLO %s/%s page size %s\n", runtime.GOOS, runtime.GOARCH, strconv.Itoa(os.Getpagesize()))
	timed("calls", func() { fib(pick(40, 32)) })
	timed("sort", func() {
		v := make([]int, pick(4000000, 200000))
		x := uint64(88172645463325252)
		for i := range v {
			x ^= x << 13
			x ^= x >> 7
			x ^= x << 17
			v[i] = int(x >> 1)
		}
		sort.Ints(v)
	})
	timed("maths", func() {
		s := 0.0
		for i := 1; i < pick(200000000, 5000000); i++ {
			s += math.Sqrt(float64(i)) * 1.0000001
		}
		if s == 0 {
			panic("x")
		}
	})
	timed("sha256", func() {
		b := make([]byte, 1<<20)
		for i := 0; i < pick(400, 20); i++ {
			sha256.Sum256(b)
		}
	})
	timed("threads", func() {
		var wg sync.WaitGroup
		for i := 0; i < 8; i++ {
			wg.Add(1)
			go func() { defer wg.Done(); fib(pick(36, 26)) }()
		}
		wg.Wait()
	})
	// an error inside the program, caught by the program itself (a signal on macOS)
	func() {
		defer func() { fmt.Println("CAUGHT", recover()) }()
		var p *[4]int
		fmt.Println(p[len(os.Args)%4])
	}()
	// a loop that never pauses must still be interrupted for others to run
	go func() {
		for i := 0; ; i++ {
			if i < 0 {
				return
			}
		}
	}()
	time.Sleep(20 * time.Millisecond)
	runtime.GC()
	fmt.Println("INTERRUPTED")
	fmt.Println("DONE")
}
