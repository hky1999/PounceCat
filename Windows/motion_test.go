package main

import (
	"image"
	"math"
	"testing"
)

func TestTracking(t *testing.T) {
	var m motion
	screen := image.Rect(-1000, -1000, 1000, 1000)
	p := image.Pt(250, 10)
	m.step(p, screen, 60, .02, 7.5, .57, 1)
	for i := 0; i < 360; i++ {
		angle := float64(i) * math.Pi / 180
		p = image.Pt(int(math.Cos(angle)*250), int(math.Sin(angle)*250))
		before := m.heading
		row, col := m.step(p, screen, 60, .02, 7.5, .57, 1)
		if math.Abs(m.heading-before) > .201 || row < 0 || row >= 194 || col < 0 || col >= 12 {
			t.Fatal("invalid turn", i)
		}
	}
	x, y := m.x, m.y
	for i := 0; i < 60; i++ {
		p = image.Pt(int(x)+i%15, int(y))
		row, _ := m.step(p, screen, 60, .02, 7.5, .57, 1)
		if row != 193 || m.x != x || m.y != y {
			t.Fatal("petting must hold position")
		}
	}
	var row int
	for i := 0; i < 360; i++ {
		row, _ = m.step(p, screen, 60, .02, 7.5, .57, 1)
	}
	if row != 192 {
		t.Fatal("no sleep")
	}
	row, _ = m.step(image.Pt(100, 100), screen, 60, .02, 7.5, .57, 1)
	if row >= 192 {
		t.Fatal("did not wake")
	}
}
func TestSheet(t *testing.T) {
	src := loadSheet()
	b := make([]byte, 60*60*4)
	for i := 0; i < 194; i++ {
		raster(src, b, 60, i, 11)
		opaque := 0
		for j := 3; j < len(b); j += 4 {
			if b[j] > 100 {
				opaque++
			}
		}
		if opaque < 180 {
			t.Fatal("missing pose", i)
		}
	}
}
