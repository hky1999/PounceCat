package main

import (
	"bytes"
	"embed"
	"image"
	"image/draw"
	"image/png"
)

//go:embed *.png
var files embed.FS
var styles = []string{"cats", "calico", "ginger", "silver", "pie"}
var labels = []string{"线描虎斑", "三花", "橘猫", "银灰", "小 Pie · 杰克罗素"}

func loadSheet(style int) *image.RGBA {
	pngData, err := files.ReadFile(styles[style] + ".png")
	if err != nil {
		panic(err)
	}
	src, err := png.Decode(bytes.NewReader(pngData))
	rows := 274
	if style == 4 {
		rows = 280
	}
	if err != nil || src.Bounds() != image.Rect(0, 0, 12*96, rows*96) {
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
