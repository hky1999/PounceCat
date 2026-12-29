//go:build windows

package main

import (
	"image"
	"math"
	"os"
	"runtime"
	"syscall"
	"time"
	"unsafe"
)

var (
	user    = syscall.NewLazyDLL("user32.dll")
	gdi     = syscall.NewLazyDLL("gdi32.dll")
	kernel  = syscall.NewLazyDLL("kernel32.dll")
	notify  = syscall.NewLazyDLL("shell32.dll").NewProc("Shell_NotifyIconW")
	update  = user.NewProc("UpdateLayeredWindow")
	cursor  = user.NewProc("GetCursorPos")
	monitor = user.NewProc("MonitorFromPoint")
	info    = user.NewProc("GetMonitorInfoW")
	dpi     = syscall.NewLazyDLL("shcore.dll").NewProc("GetDpiForMonitor")
	def     = user.NewProc("DefWindowProcW")
)

type point struct{ X, Y int32 }
type rect struct{ Left, Top, Right, Bottom int32 }
type monitorInfo struct {
	Size         uint32
	Bounds, Work rect
	Flags        uint32
}
type windowClass struct {
	Style                                    uint32
	Callback                                 uintptr
	Extra, WindowExtra                       int32
	Instance, Icon, Cursor, Background, Menu uintptr
	Name                                     *uint16
}
type notifyData struct {
	Size                uint32
	Window              uintptr
	ID, Flags, Callback uint32
	Icon                uintptr
	Tip                 [128]uint16
	State, Mask         uint32
	Info                [256]uint16
	Version             uint32
	Title               [64]uint16
	InfoFlags           uint32
	GUID                [16]byte
	Balloon             uintptr
}
type dibHeader struct {
	Size          uint32
	Width, Height int32
	Planes, Depth uint16
	Other         [6]uint32
}

func wide(s string) *uint16 { p, _ := syscall.UTF16PtrFromString(s); return p }

var (
	sheet                                = loadSheet(0)
	style                                int
	feedback                             press
	buttonState                          = user.NewProc("GetAsyncKeyState")
	started                              = time.Now()
	basePixels                           []byte
	hwnd, ballWindow                     uintptr
	petLayer, ballLayer                  surface
	ballEnabled                          = true
	ballShown                            bool
	spin                                 float64
	waveStart                            time.Time
	tray                                 notifyData
	cat                                  motion
	last                                 time.Time
	paused                               bool
	sizeIndex, speedIndex, distanceIndex = 1, 1, 1
	previousFrame                        int
	lastMonitor                          uintptr
	area                                 image.Rectangle
	scale                                = 1.0
)

type surface struct {
	dc, bitmap, original uintptr
	pixels               []byte
	size                 int
}

func (s *surface) releaseBitmap() {
	if s.bitmap != 0 {
		gdi.NewProc("SelectObject").Call(s.dc, s.original)
		gdi.NewProc("DeleteObject").Call(s.bitmap)
		s.bitmap = 0
	}
}
func (s *surface) close() {
	s.releaseBitmap()
	if s.dc != 0 {
		gdi.NewProc("DeleteDC").Call(s.dc)
	}
}
func (s *surface) resize(n int) {
	s.releaseBitmap()
	if s.dc == 0 {
		s.dc, _, _ = gdi.NewProc("CreateCompatibleDC").Call(0)
	}
	header := dibHeader{Size: 40, Width: int32(n), Height: -int32(n), Planes: 1, Depth: 32}
	var addr unsafe.Pointer
	s.bitmap, _, _ = gdi.NewProc("CreateDIBSection").Call(s.dc, uintptr(unsafe.Pointer(&header)), 0, uintptr(unsafe.Pointer(&addr)), 0, 0)
	if s.bitmap == 0 || addr == nil {
		panic("Cannot create overlay surface")
	}
	s.original, _, _ = gdi.NewProc("SelectObject").Call(s.dc, s.bitmap)
	s.pixels = unsafe.Slice((*byte)(addr), n*n*4)
	s.size = n
}
func (s *surface) present(window uintptr, pos point) bool {
	sz := point{int32(s.size), int32(s.size)}
	var zero point
	blend := [4]byte{0, 0, 255, 1}
	ok, _, _ := update.Call(window, 0, uintptr(unsafe.Pointer(&pos)), uintptr(unsafe.Pointer(&sz)), s.dc, uintptr(unsafe.Pointer(&zero)), 0, uintptr(unsafe.Pointer(&blend)), 2)
	return ok != 0
}
func showBall(on bool) {
	if on == ballShown {
		return
	}
	var cmd uintptr
	if on {
		cmd = 4
	}
	user.NewProc("ShowWindow").Call(ballWindow, cmd)
	ballShown = on
}

var secondary []byte

func mouse() point {
	var p point
	cursor.Call(uintptr(unsafe.Pointer(&p)))
	return p
}
func tick() bool {
	now := time.Now()
	dt := now.Sub(last).Seconds()
	last = now
	p := mouse()
	m, _, _ := monitor.Call(*(*uintptr)(unsafe.Pointer(&p)), 2)
	if m != lastMonitor {
		screen := monitorInfo{Size: 40}
		if ok, _, _ := info.Call(m, uintptr(unsafe.Pointer(&screen))); ok == 0 {
			return false
		}
		r := screen.Bounds
		area = image.Rect(int(r.Left), int(r.Top), int(r.Right), int(r.Bottom))
		var dx, dy uint32
		dpi.Call(m, 0, uintptr(unsafe.Pointer(&dx)), uintptr(unsafe.Pointer(&dy)))
		scale = limit(float64(dx)/96, 1, 4)
		lastMonitor = m
	}
	n := int([3]float64{42, 60, 88}[sizeIndex] * scale)
	left, _, _ := buttonState.Call(1)
	right, _, _ := buttonState.Call(2)
	active := feedback.step(left&0x8000 != 0, right&0x8000 != 0, image.Pt(int(p.X), int(p.Y)), now.Sub(started).Seconds()+2, cat, n)
	dim := n
	if active {
		dim = n * 3
	}
	if petLayer.size != dim || len(basePixels) != n*n*4 {
		petLayer.resize(dim)
		previousFrame = -1
		secondary = make([]byte, n*n*4)
		basePixels = make([]byte, n*n*4)
	}
	if style == 4 && ballEnabled {
		d := 2 * int(11*scale+.5)
		if ballLayer.size != d {
			ballLayer.resize(d)
		}
		spin += (float64(int(p.X)-cat.last.X) + .7*float64(int(p.Y)-cat.last.Y)) / (float64(d) / 2)
		squash := feedback.progress(.185, .27) - feedback.progress(.36, .58) - .35*math.Sin(math.Pi*limit((feedback.clock-.36)/.22, 0, 1))
		paintBall(ballLayer.pixels, d, spin, squash)
		if !ballLayer.present(ballWindow, point{p.X - int32(d/2), p.Y - int32(d/2)}) {
			return false
		}
		showBall(true)
	} else {
		showBall(false)
	}
	row, col := cat.step(image.Pt(int(p.X), int(p.Y)), area, n, dt,
		[3]float64{4.2, 7.5, 12}[speedIndex], [3]float64{.49, .57, .85}[distanceIndex], scale)
	if style == 4 && (feedback.left || feedback.right) {
		cat.idle = 0
	}
	cx, cy, blendAmount := cat.x, cat.y, cat.blend
	if active || feedback.clock < .58 {
		waveStart = time.Time{}
	}
	if feedback.clock < .58 {
		cx, cy, row, col, blendAmount = feedback.jump(cat, n)
	} else if style == 4 && !active {
		elapsed := cat.idle - 2
		if !waveStart.IsZero() {
			elapsed = now.Sub(waveStart).Seconds()
			if elapsed >= 3 {
				waveStart = time.Time{}
			}
		} else if cat.pet {
			elapsed = -1
		}
		if elapsed >= 0 && elapsed < 3 {
			row, col, blendAmount = greeting(elapsed, cat.heading)
		}
	}
	mix := int(blendAmount * 32)
	key := (row*12+col)*33 + mix
	if previousFrame != key {
		raster(sheet, basePixels, n, row, col)
		if (row < 192 || row >= 226) && mix > 0 {
			next := row/48*48 + (row+1)%48
			if row >= 226 {
				next = 226 + (row-226+1)%48
			}
			raster(sheet, secondary, n, next, col)
			for i, v := range basePixels {
				basePixels[i] = byte((int(v)*(32-mix) + int(secondary[i])*mix) / 32)
			}
		}
		previousFrame = key
	}
	pos := point{int32(cx) - int32(dim/2), int32(cy) - int32(dim/2)}
	pixels := petLayer.pixels
	if active {
		clear(pixels)
		for i := 0; i < n; i++ {
			copy(pixels[((i+n)*dim+n)*4:], basePixels[i*n*4:(i+1)*n*4])
		}
		feedback.paint(pixels, dim, n, image.Pt(int(pos.X), int(pos.Y)), style == 4)
	} else {
		copy(pixels, basePixels)
	}
	return petLayer.present(hwnd, pos)
}
func menu() {
	h, _, _ := user.NewProc("CreatePopupMenu").Call()
	defer user.NewProc("DestroyMenu").Call(h)
	add := func(id, flags uintptr, text string) {
		str := wide(text)
		user.NewProc("AppendMenuW").Call(h, flags, id, uintptr(unsafe.Pointer(str)))
		runtime.KeepAlive(str)
	}
	if paused {
		add(1, 0, "继续追逐")
	} else {
		add(1, 0, "暂停并隐藏")
	}
	add(0, 0x800, "")
	for i, label := range labels {
		var flag uintptr
		if style == i {
			flag = 8
		}
		add(uintptr(10+i), flag, label)
	}
	add(0, 0x800, "")
	if style == 4 {
		if !paused {
			add(6, 0, "小 Pie 拜拜")
		}
		var checked uintptr
		if ballEnabled {
			checked = 8
		}
		add(7, checked, "网球指针")
	}
	add(2, 0, "大小 · "+[3]string{"迷你", "标准", "大号"}[sizeIndex])
	add(3, 0, "追赶速度 · "+[3]string{"慢悠悠", "轻快", "飞奔"}[speedIndex])
	add(4, 0, "跟随距离 · "+[3]string{"贴近", "适中", "远一点"}[distanceIndex])
	add(0, 0x800, "")
	add(5, 0, "退出追光猫")
	p := mouse()
	user.NewProc("SetForegroundWindow").Call(hwnd)
	id, _, _ := user.NewProc("TrackPopupMenu").Call(h, 0x102, uintptr(p.X), uintptr(p.Y), 0, hwnd, 0)
	if id >= 10 && id < 15 && style != int(id)-10 {
		style = int(id) - 10
		waveStart = time.Time{}
		sheet = loadSheet(style)
		previousFrame = -1
		cat = motion{}
	}
	switch id {
	case 6:
		feedback = press{}
		waveStart = time.Now()
		cat.idle = 0
	case 7:
		ballEnabled = !ballEnabled
	case 1:
		waveStart = time.Time{}
		showBall(false)
		paused = !paused
		if paused {
			user.NewProc("ShowWindow").Call(hwnd, 0)
		} else {
			cat = motion{}
			tick()
			user.NewProc("ShowWindow").Call(hwnd, 4)
		}
	case 2:
		sizeIndex = (sizeIndex + 1) % 3
	case 3:
		speedIndex = (speedIndex + 1) % 3
	case 4:
		distanceIndex = (distanceIndex + 1) % 3
	case 5:
		user.NewProc("DestroyWindow").Call(hwnd)
	}
}
func procedure(h uintptr, msg uint32, w, l uintptr) uintptr {
	switch msg {
	case 0x113:
		if !paused {
			tick()
		}
	case 0x8001:
		if l == 0x205 || l == 0x202 {
			menu()
		}
	case 0x7e:
		lastMonitor = 0
	case 2:
		if h == hwnd {
			user.NewProc("PostQuitMessage").Call(0)
		}
	default:
		v, _, _ := def.Call(h, uintptr(msg), w, l)
		return v
	}
	return 0
}

func main() {
	runtime.LockOSThread()
	smoke := len(os.Args) > 1 && os.Args[1] == "--smoke"
	user.NewProc("SetProcessDpiAwarenessContext").Call(^uintptr(3))
	name := wide("PounceCatOverlay")
	instance, _, _ := kernel.NewProc("GetModuleHandleW").Call(0)
	class := windowClass{Instance: instance, Name: name, Callback: syscall.NewCallback(procedure)}
	if ok, _, _ := user.NewProc("RegisterClassW").Call(uintptr(unsafe.Pointer(&class))); ok == 0 {
		panic("Cannot register window")
	}
	// Layered, click-through, no taskbar button, topmost, never activate on mouse input.
	create := func() uintptr {
		h, _, _ := user.NewProc("CreateWindowExW").Call(0x080800a8, uintptr(unsafe.Pointer(name)), uintptr(unsafe.Pointer(name)), 0x80000000, 0, 0, 1, 1, 0, 0, instance, 0)
		if h == 0 {
			panic("Cannot create window")
		}
		return h
	}
	hwnd = create()
	ballWindow = create()
	runtime.KeepAlive(name)
	defer user.NewProc("DestroyWindow").Call(ballWindow)
	defer petLayer.close()
	defer ballLayer.close()
	if !tick() {
		panic("Cannot render cat")
	}
	if smoke {
		style = 4
		sheet = loadSheet(style)
		previousFrame = -1
		waveStart = time.Now().Add(-time.Second)
		if !tick() || !ballShown {
			panic("Cannot render Pie")
		}
		user.NewProc("DestroyWindow").Call(hwnd)
		return
	}
	petLayer.resize(32)
	raster(sheet, petLayer.pixels, 32, 12, 0)
	mask, _, _ := gdi.NewProc("CreateBitmap").Call(32, 32, 1, 1, 0)
	iconInfo := struct {
		Icon, X, Y  uint32
		Mask, Color uintptr
	}{1, 0, 0, mask, petLayer.bitmap}
	icon, _, _ := user.NewProc("CreateIconIndirect").Call(uintptr(unsafe.Pointer(&iconInfo)))
	gdi.NewProc("DeleteObject").Call(mask)
	defer user.NewProc("DestroyIcon").Call(icon)
	tray = notifyData{Window: hwnd, ID: 1, Flags: 7, Callback: 0x8001, Icon: icon}
	tray.Size = uint32(unsafe.Sizeof(tray))
	copy(tray.Tip[:], syscall.StringToUTF16("追光猫 · PounceCat"))
	if ok, _, _ := notify.Call(0, uintptr(unsafe.Pointer(&tray))); ok == 0 {
		panic("Tray icon unavailable")
	}
	defer notify.Call(2, uintptr(unsafe.Pointer(&tray)))
	tick()
	user.NewProc("ShowWindow").Call(hwnd, 4)
	user.NewProc("SetTimer").Call(hwnd, 1, 16, 0)
	var msg [8]uintptr
	get := user.NewProc("GetMessageW")
	dispatch := user.NewProc("DispatchMessageW")
	for {
		v, _, _ := get.Call(uintptr(unsafe.Pointer(&msg)), 0, 0, 0)
		if int32(v) <= 0 {
			break
		}
		dispatch.Call(uintptr(unsafe.Pointer(&msg)))
	}
}
