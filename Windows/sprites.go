package main

import (
	"bytes"
	_ "embed"
	"image"
	"image/draw"
	"image/png"
)

//go:embed cats.png
var pngData []byte

func loadSheet() *image.RGBA {
	src, err := png.Decode(bytes.NewReader(pngData))
	if err != nil || src.Bounds() != image.Rect(0, 0, 12*96, 194*96) {
		panic("Invalid cat sprite sheet")
	}
	result := image.NewRGBA(src.Bounds())
	draw.Draw(result, result.Bounds(), src, image.Point{}, draw.Src)
	return result
}

// Premultiplied BGRA pixels for UpdateLayeredWindow.
func raster(sheet *image.RGBA, dest []byte, n, row, col int) {
	for y := 0; y < n; y++ {
		sy := (float64(y)+.5)*96/float64(n) - .5
		if sy < 0 {
			sy = 0
		}
		if sy > 94.999 {
			sy = 94.999
		}
		iy := int(sy)
		fy := sy - float64(iy)
		for x := 0; x < n; x++ {
			sx := limit((float64(x)+.5)*96/float64(n)-.5, 0, 94.999)
			ix := int(sx)
			fx := sx - float64(ix)
			start := sheet.PixOffset(col*96+ix, row*96+iy)
			for i, c := range [4]int{2, 1, 0, 3} {
				a := start + c
				b := a + sheet.Stride
				top := float64(sheet.Pix[a])*(1-fx) + float64(sheet.Pix[a+4])*fx
				bottom := float64(sheet.Pix[b])*(1-fx) + float64(sheet.Pix[b+4])*fx
				dest[(y*n+x)*4+i] = byte(top*(1-fy) + bottom*fy + .5)
			}
		}
	}
}
