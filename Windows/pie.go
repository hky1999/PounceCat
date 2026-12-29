package main

import "math"

// Ease from the current heading to face the viewer and back. The six
// extra rows contain 72 poses of the two-paw greeting at 30 fps.
func greeting(elapsed, heading float64) (row, col int, blend float64) {
	u := math.Min(elapsed, 3-elapsed) / .3
	if u >= 1 {
		frame := min(71, int((elapsed-.3)*30))
		return 274 + frame/12, frame % 12, 0
	}
	angle := heading + math.Remainder(math.Pi/2-heading, 2*math.Pi)*u*u*(3-2*u)
	sample := math.Mod(angle*24/math.Pi, 48)
	if sample < 0 {
		sample += 48
	}
	return int(sample) % 48, 0, sample - math.Floor(sample)
}

// Anti-aliased tennis ball on its own click-through layer. Keep the highlight
// fixed while the seams roll, and preserve the cursor hotspot on compression.
func paintBall(buf []byte, n int, spin, squash float64) {
	sn, cs := math.Sincos(spin)
	radius := float64(n) * .42
	for j := 0; j < n; j++ {
		y := (float64(j) + .5 - float64(n)/2) / (radius * (1 - .20*squash))
		for i := 0; i < n; i++ {
			x := (float64(i) + .5 - float64(n)/2) / (radius * (1 + .12*squash))
			r := math.Hypot(x, y)
			a := limit((1.03-r)*radius+.5, 0, 1)
			light := limit(1-math.Hypot(x+.36, y+.42)/1.44, 0, 1)
			u, v := x*cs+y*sn, y*cs-x*sn
			seam := limit((.085-math.Abs(math.Abs(v)-.21-1.55*u*u)/math.Hypot(1, 3.1*u))*radius+.5, 0, 1)
			fill := limit((.90-r)*radius+.5, 0, 1)
			rgb := [3]float64{18 + 105*light*light, 175 + 80*light, 117 + 137*light}
			k := 4 * (j*n + i)
			for c, border := range [3]float64{38, 65, 54} {
				buf[k+c] = byte(a * (border*(1-fill) + fill*(rgb[c]*(1-seam)+255*seam)))
			}
			buf[k+3] = byte(255 * a)
		}
	}
}
