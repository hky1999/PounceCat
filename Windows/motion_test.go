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
		if math.Abs(m.heading-before) > .201 || row < 0 || row >= 226 || col < 0 || col >= 12 {
			t.Fatal("invalid turn", i)
		}
	}
	x, y := m.x, m.y
	for i := 0; i < 60; i++ {
		p = image.Pt(int(x)+i%15, int(y))
		row, _ := m.step(p, screen, 60, .02, 7.5, .57, 1)
		if row >= 48 || m.x != x || m.y != y {
			t.Fatal("petting must hold position")
		}
	}
	var row int
	for i := 0; i < 360; i++ {
		row, _ = m.step(p, screen, 60, .02, 7.5, .57, 1)
	}
	if row < 193 || row >= 226 {
		t.Fatal("no belly rub")
	}
	row, _ = m.step(image.Pt(100, 100), screen, 60, .02, 7.5, .57, 1)
	if row >= 192 {
		t.Fatal("did not wake")
	}
}
func TestSheet(t *testing.T) {
	for style := range styles {
		src := loadSheet(style)
		b := make([]byte, 60*60*4)
		for i := 0; i < src.Bounds().Dy()/96; i++ {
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
}

func TestPressAndRest(t *testing.T) {
	var p press
	pt := image.Pt(100, 100)
	m0 := motion{x: 40, y: 90}
	p.step(true, false, pt, 10.1, m0, 60)
	p.step(true, false, pt, 10.4, m0, 60)
	x, y, row, col, _ := p.jump(m0, 60)
	if p.reach < .99 || row < 226 || col != 8 || math.Abs(x-76.6) > 1 || math.Abs(y-82) > 1 {
		t.Fatal("jump", x, y, row, col)
	}
	p.step(false, false, pt, 10.5, m0, 60)
	if p.step(false, false, pt, 10.8, m0, 60) || p.clock < .58 || !p.step(false, true, pt, 11, m0, 60) {
		t.Fatal("button transition")
	}
	var m motion
	r := image.Rect(0, 0, 1920, 1080)
	row = 0
	for i := 0; i < 400; i++ {
		row, _ = m.step(pt, r, 60, .02, 7.5, .57, 1)
	}
	if row != 192 {
		t.Fatal("no sleep")
	}
	pt = image.Pt(int(m.x), int(m.y))
	for i := 0; i < 152; i++ {
		row, _ = m.step(pt, r, 60, .02, 7.5, .57, 1)
		if i < 150 && row >= 193 {
			t.Fatal("early lie down")
		}
	}
	if row < 193 {
		t.Fatal("did not lie down")
	}
}

func TestGreetingAndBall(t *testing.T) {
	for i := 0; i < 3000; i++ {
		row, col, blend := greeting(float64(i)/1000, -2.3)
		if row < 0 || row >= 280 || col < 0 || col > 11 || (row >= 48 && (row < 274 || blend != 0)) {
			t.Fatal(i, row, col, blend)
		}
	}
	const n = 22
	var b [n * n * 4]byte
	for _, compression := range []float64{0, 1, -.35} {
		paintBall(b[:], n, .42, compression)
		if b[3] != 0 || b[4*(n/2*n+n/2)+3] != 255 {
			t.Fatal("ball hotspot")
		}
		for i := 0; i < len(b); i += 4 {
			if max(b[i], b[i+1], b[i+2]) > b[i+3] {
				t.Fatal("not premultiplied")
			}
		}
	}
}
