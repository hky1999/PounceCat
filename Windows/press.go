package main

import (
	"image"
	"math"
)

// Button feedback uses only the current primary and secondary button states.
type press struct {
	startX, startY, heading, angle, clock float64
	left, right                           bool
	point                                 image.Point
	down, release, throw, reach, toss     float64
}

func (p *press) step(left, right bool, point image.Point, now float64, m motion, n int) bool {
	if left {
		if !p.left {
			p.down = now
			p.startX, p.startY, p.heading = m.x, m.y, m.heading
			dx := float64(point.X) - m.x
			dy := float64(point.Y) - m.y - float64(n)*.16
			p.angle = math.Max(-.44, math.Atan2(dy, math.Max(.1, math.Abs(dx))))
			if dx < 0 {
				p.angle = math.Pi - p.angle
			}
			p.release = math.Inf(1)
			p.throw = 0
		}
		p.point = point
	} else if p.left {
		p.release = math.Max(now, p.down+.36)
	}
	if right && !p.right {
		p.point = point
		p.throw = now
	}
	p.left, p.right = left, right
	p.clock = math.Min(.36, now-p.down) + math.Max(0, now-p.release)
	p.reach = p.progress(.06, .215) - p.progress(.36, .58)
	p.toss = limit((now-p.throw)/.65, 0, 1)
	return p.toss < 1
}

func (p press) progress(a, b float64) float64 {
	u := limit((p.clock-a)/(b-a), 0, 1)
	return u * u * (3 - 2*u)
}

func (p press) jump(m motion, n int) (x, y float64, row, col int, blend float64) {
	x, y, base := p.startX, p.startY, p.heading
	if p.clock >= .36 {
		x, y, base = m.x, m.y, m.heading
	}
	h := base + p.reach*math.Remainder(p.angle-base, 2*math.Pi)
	sample := math.Mod(h*24/math.Pi, 48)
	if sample < 0 {
		sample += 48
	}
	row = 226 + int(sample)%48
	blend = sample - math.Floor(sample)
	times := [12]float64{0, .05, .08, .11, .15, .18, .215, .24, .27, .42, .48, .54}
	for i, t := range times {
		if math.Abs(p.clock-t) < math.Abs(p.clock-times[col]) {
			col = i
		}
	}
	// Stay on the planted frame until the button is released.
	if p.clock >= .27 && p.clock <= .36 {
		col = 8
	}
	z, c := math.Sincos(p.angle)
	side := math.Abs(c)
	toeX := side*39 - z*6.7
	if c < 0 {
		toeX = -toeX
	}
	toeY := 27 + 7*z + side*3
	advance := p.progress(.065, .27) - p.progress(.36, .58)
	hop := math.Sin(math.Pi * limit((p.clock-.065)/.205, 0, 1))
	x += (float64(p.point.X) - toeX*float64(n)/100 - x) * advance
	y += (float64(p.point.Y)-toeY*float64(n)/100-y)*advance - float64(n)*.18*hop
	return
}
func (p *press) paint(buf []byte, dim, n int, origin image.Point, dog bool) {
	sc := float64(n) / 100
	disc := func(x, y, r float64, color uint32) {
		x, y, r = x*sc, y*sc, r*sc
		for j := max(0, int(y-r)); j < min(dim, int(y+r+1)); j++ {
			for i := max(0, int(x-r)); i < min(dim, int(x+r+1)); i++ {
				a, b := float64(i)-x, float64(j)-y
				if a*a+b*b > r*r {
					continue
				}
				k := (j*dim + i) * 4
				buf[k], buf[k+1], buf[k+2], buf[k+3] = byte(color), byte(color>>8), byte(color>>16), 255
			}
		}
	}
	const ink = 0x343440
	x, y := float64(p.point.X-origin.X)/sc, float64(p.point.Y-origin.Y)/sc
	mid := float64(dim) / sc / 2
	dx := x - mid
	t := p.toss
	if t < 1 {
		dir := 1.0
		if dx < 0 {
			dir = -1
		}
		x += dir * (8 + 52*t)
		y -= 9 + 40*math.Abs(math.Sin(2*math.Pi*t))*(1-t)
		color := uint32(0xf17799)
		if dog {
			color = 0xbad940
		}
		disc(x, y, 11, ink)
		disc(x, y, 8.8, color)
		sn, cs := math.Sincos(t * 10 * dir)
		for i := -6; i <= 6; i++ {
			for _, s := range []float64{-1, 1} {
				u := float64(i)
				v := s*3 + u*u/14
				if dog {
					v = s * (2 + u*u/10)
				}
				disc(x+cs*u-sn*v, y+sn*u+cs*v, 1, 0xfffdfa)
			}
		}
	}
}
