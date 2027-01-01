package main

import "core:fmt"

add :: proc(a: int, b: int) -> int {
	return a + b
}

main :: proc() {
	fmt.println(add(1, 2))
}
