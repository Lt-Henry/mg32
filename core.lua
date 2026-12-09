-- process state
STATE_BORN = 1
STATE_ALIVE = 2
STATE_SLEEP = 3
STATE_DEAD = 4

-- scan codes
K_A = 4
K_B = 5
K_C = 6
K_D = 7
K_E = 8
K_F = 9
K_G = 10
K_H = 11
K_I = 12
K_J = 13
K_K = 14
K_L = 15
K_M = 16
K_N = 17
K_O = 18
K_P = 19
K_Q = 20
K_R = 21
K_S = 22
K_T = 23
K_U = 24
K_V = 25
K_W = 26
K_X = 27
K_Y = 28
K_Z = 29

K_RETURN = 40
K_ESCAPE = 41
K_BACKSPACE = 42
K_TAB = 43
K_SPACE = 44

K_RIGHT = 79
K_LEFT = 80
K_DOWN = 81
K_UP = 82

-- mouse buttons
M_LEFT = 1
M_MIDDLE = 2
M_RIGHT = 3
M_X1 = 4
M_X2 = 5

-- gamepad buttons
GP_A = 0
GP_B = 1
GP_X = 2
GP_Y = 3
GP_BACK = 4
GP_GUIDE = 5
GP_START = 6
GP_LEFT_STICK = 7
GP_RIGHT_STICK = 8
GP_LEFT_SHOULDER = 9
GP_RIGHT_SHOULDER = 10
GP_DPAD_UP = 11
GP_DPAD_DOWN = 12
GP_DPAD_LEFT = 13
GP_DPAD_RIGHT = 14

-- gamepad joystick
GP_LEFT = 0
GP_RIGHT = 2
GP_TRIGGER = 4

-- shape
S_POINT = 0
S_CIRCLE = 1
S_BOX = 2

--flip mode
F_NORMAL = 0
F_HORIZONTAL = 1
F_VERTICAL = 2
F_HORIZONTAL_AND_VERTICAL = 3

Z_TOP = 256
Z_BOTTOM = -256

A_LOOP = 1

me = nil
_process = {}
_process_frame = {}
_incoming = {}
_id = 32
_last_ticks = 0
_layer = {}
_layer[0] = {
        x = 0,
        y = 0,
        z = 0,
        rx = 1,
        ry = 1
    }
_camera = {
        x = 0,
        y = 0,
        cx = 0,
        cy = 0
    }

function _cb_screen_change(w,h)
    _camera.cx = w/2
    _camera.cy = h/2
    --io.write("screen size:"..w.."x"..h.."\n")
end

function frame()
    if me == nil then

        -- main function

        -- copy current list of process
        _process_frame = {}
        for k,v in pairs(_process) do
            _process_frame[k] = v
        end

        mg32_start_frame()

        local current_ticks = mg32_ticks()
        local ticks = current_ticks - _last_ticks
        _last_ticks = current_ticks

        local _tmp = {}

        -- iterate over process
        for k,v in pairs(_process) do
            me = v
            local status = coroutine.status(v.thread)
            --print(status)
            if status ~= "suspended" then
                print(status)
            end
            
            if status == "suspended" and v.state ~= STATE_DEAD then
                if v.state == STATE_BORN then
                    v.state = STATE_ALIVE
                    coroutine.resume(v.thread,table.unpack(v.args))
                elseif v.state == STATE_ALIVE then
                    v.ticks = ticks
                    local dbg = coroutine.resume(v.thread)
                    --print(dbg)
                end

                local current_status = coroutine.status(v.thread)

                if current_status == "suspended" then
                    table.insert(_tmp,v)

                    local wx = _layer[v.layer].x + v.x - v.px
                    local wy = _layer[v.layer].y + v.y - v.py
                    local wz = _layer[v.layer].z + v.z

                    if v.angle ~= 0 or v.flip ~= F_NORMAL or v.opacity ~=1 then
                        mg32_draw_texture_ex(v.bank,v.texture, wx, wy, wz,v.flip,v.angle,v.opacity,v.px,v.py)
                    else
                        mg32_draw_texture(v.bank,v.texture, wx, wy, wz)
                    end

                    --draw_hitbox(v)
                
                elseif current_status == "dead" then
                    v.state = STATE_DEAD
                    print(debug.traceback(v.thread))
                end

            elseif status == "dead" then
                v.state = STATE_DEAD
                print(debug.traceback(v.thread))
            end
        end

        _process = _tmp
        me = nil
        mg32_end_frame()

    else
        _animation_update()

        coroutine.yield()
    end
end

function create(p,...)

    local cr = coroutine.create(p)

    local child = {
        id = _id,
        fn = p,
        thread = cr,
        state = STATE_BORN,
        args = {...},
        parent = me,
        
        mode = 0,

        bank = -1,
        texture = 0,
        x = 0,
        y = 0,
        z = 0,
        layer = 0,

        -- pivot point
        px = 0,
        py = 0,

        angle = 0,
        flip = F_NORMAL,
        opacity = 1,

        shape = S_POINT,
        radius = 0,
        width = 0,
        height = 0,

        animation = {
            active = false,
            clock = 0,
            time = 0,
            start = 0,
            count = 0,
            row = 0,
            options = 0
        },

        ticks= 0

    }

    table.insert(_process, child)
    _id = _id + 1

    return child
end

function type_of(p)
    return p.fn
end

function is_dead(p)
    return p.state == STATE_DEAD
end

function is_alive(p)
    return p.state ~= STATE_DEAD
end

function kill(p)
    if p then
        p.state = STATE_DEAD
    end
end

function _killtree_r(p)
    for k,v in pairs(_process) do
        if v.state ~= STATE_DEAD and v.parent == p then
            v.state = STATE_DEAD
            _killtree_r(v)
        end
    end
end

function killtree(p)
    if p then
        p.state = STATE_DEAD
    end
    _killtree_r(p)
end

function find(p)
    local found = nil

    for k,v in pairs(_process) do
        if v.fn == p then
            found = v
            break
        end
    end

    return found
end

function all(p)
    local tmp = {}
    local n = 1
    for k,v in pairs(_process) do
        if v.fn == p and v.state == STATE_ALIVE then
            tmp[n] = v
            --table.insert(tmp,v)
            n = n + 1
        end
    end

    return tmp
end

function wait(ms)
    local count = 0
    
    while count<ms do
        count = count + me.ticks
        frame()
    end
end

function create_box(a)
    if not a then
        a = me
    end

    local w,h,tw,th = get_bank_info(a.bank)

    a.shape = S_BOX
    a.width = tw
    a.height = th
    a.px = tw/2
    a.py = th/2
end

function create_circle(a)
    if not a then
        a = me
    end

    local w,h,tw,th = get_bank_info(a.bank)

    a.shape = S_CIRCLE

    a.radius = tw
    if th>tw then a.radius = th end

    a.px = tw/2
    a.py = th/2
end


function collision(a)
    local b = me
    local p = nil

    if is_dead(b) then
        return nil
    end

    for k,v in pairs(all(a)) do
        if is_dead(v) == false then

            if b.shape == S_CIRCLE and v.shape == S_CIRCLE then
                if dist(v,b) < (v.radius + b.radius) then
                    p = v
                    break
                end
            end

            if b.shape == S_POINT and v.shape == S_CIRCLE then
                if dist(v,b) < v.radius then
                    p = v
                    break
                end
            end

            if b.shape == S_CIRCLE and v.shape == S_POINT then
                if dist(v,b) < b.radius then
                    p = v
                    break
                end
            end

            if b.shape == S_POINT and v.shape == S_POINT then
                if dist(v,b) < 1 then
                    p = v
                    break
                end
            end

            if b.shape == S_POINT and v.shape == S_BOX then
                local wh = v.width/2
                local hh = v.height/2

                local x1 = v.x - wh
                local x2 = v.x + wh
                local y1 = v.y - hh
                local y2 = v.y + hh

                if b.x>= x1 and b.x<=x2 and b.y>=y1 and b.y<=y2 then
                    p = v
                    break
                end
            end

            if b.shape == S_BOX and v.shape == S_POINT then
                local wh = b.width/2
                local hh = b.height/2

                local x1 = b.x - wh
                local x2 = b.x + wh
                local y1 = b.y - hh
                local y2 = b.y + hh

                if v.x>= x1 and v.x<=x2 and v.y>=y1 and v.y<=y2 then
                    p = v
                    break
                end
            end

            if b.shape == S_BOX and v.shape == S_CIRCLE then
                local wh = b.width/2
                local hh = b.height/2

                local x1 = b.x - wh
                local x2 = b.x + wh
                local y1 = b.y - hh
                local y2 = b.y + hh

                local testx = v.x
                local testy = v.y

                if v.x < x1 then testx = x1 end
                if v.x > x2 then testx = x2 end
                if v.y < y1 then testy = y1 end
                if v.y > y2 then testy = y2 end

                local distx = v.x - testx
                local disty = v.y - testy

                local distt = math.sqrt( (distx*distx) + (disty*disty))

                if distt < v.radius then
                    p = v
                    break
                end
            end
        end
    end

    return p
end

function dist(a,b)
    if not a then
        return 0
    end

    if not b then
        b = me
    end

    if not b then
        return 0
    end

    local vx = (a.x  - b.x )
    local vy = (a.y  - b.y )

    return math.sqrt((vx*vx)+(vy*vy))

end

function point_dist(x1,y1,x2,y2)
    local vx = (x1  - x2)
    local vy = (y1  - y2)

    return math.sqrt((vx*vx)+(vy*vy))
end

function angle(a,b)
    if not b then
        b = me
    end

    local vx = a.x - b.x
    local vy = a.y - b.y

    local vd = math.sqrt((vx*vx)+(vy*vy))

    vx = vx/vd
    vy = vy/vd

    local cos_alpha = vx*1 + vy*0

    local degrees = math.deg(math.acos(cos_alpha))

    if (vy<0) then
        degrees = 360 - degrees
    end

    return degrees
end

function advance(steps)

    local sx = steps * math.cos(math.rad(me.angle))
    local sy = steps * math.sin(math.rad(me.angle))
    me.x = me.x + sx
    me.y = me.y + sy
end

function exit()
    mg32_exit()
end

function get_screen_size()
    return mg32_get_screen_size()
end

function set_screen_size(w,h)
    return mg32_set_screen_size(w,h)
end

function set_screen_color(c)
    mg32_set_screen_color(c.r,c.g,c.b)
end

function rgba(r,g,b,a)
    local c = {}
    c.r = r
    c.g = g
    c.b = b
    c.a = a
    return c
end

function rgb(r,g,b)
    return rgba(r,g,b,255)
end

function draw(texture,x,y,z,bank)
    mg32_draw_texture(bank,texture,x,y,z)
end

function draw_text(txt,x,y,z,bank)
    w,h,tw,th = get_bank_info(bank)
    nw = w // tw
    nh = h // th

    for n = 1, #txt do
        c = txt:byte(n)

        if (c>31 and c<127) then
            c = c - 32
            tx = c % nw
            ty = c // nw
            mg32_draw_texture(bank,tile(tx,ty),x,y,z)
        end
        x = x + tw
    end

end

function draw_rectangle(x,y,z,w,h,c)
    mg32_draw_rectangle(x,y,z,w,h,c.r,c.g,c.b,c.a)
end

function draw_line(x1,y1,x2,y2,z,c)
    mg32_draw_line(x1,y1,x2,y2,z,c.r,c.g,c.b,c.a)
end

function draw_circle(x,y,z,r,s,c)
    local radians = math.pi * 2.0 / s
    local angle1 = 0
    local angle2 = radians
    
    for n=0, s do
        local x1 = x + (math.cos(angle1) * r)
        local y1 = y + (math.sin(angle1) * r)
        
        local x2 = x + (math.cos(angle2) * r)
        local y2 = y + (math.sin(angle2) * r)
        
        mg32_draw_line(x1,y1,x2,y2,z,c.r,c.g,c.b,c.a)
    
        angle1 = angle1 + radians
        angle2 = angle2 + radians
    end
end

function draw_hitbox(t)
    if t.shape == S_BOX then
        local wh = t.width/2
        local hh = t.height/2

        local x1 = t.x - wh
        local x2 = t.x + wh
        local y1 = t.y - hh
        local y2 = t.y + hh

        draw_line(x1,y1,x2,y1,t.z+1,rgb(255,0,0))
        draw_line(x2,y1,x2,y2,t.z+1,rgb(255,0,0))
        draw_line(x1,y1,x1,y2,t.z+1,rgb(255,0,0))
        draw_line(x1,y2,x2,y2,t.z+1,rgb(255,0,0))
    end
end

function create_layer(layer,depth,ratiox,ratioy)

    _layer[layer] = {
        x = 0,
        y = 0,
        z = depth,
        rx = ratiox,
        ry = ratioy
    }
end

function move_camera(x, y)

    _camera.x = x
    _camera.y = y

    for k,v in ipairs(_layer) do
        v.x =( -_camera.x * v.rx) + _camera.cx
        v.y = (-_camera.y * v.ry) + _camera.cy
    end
end

function get_camera()
    return _camera.x,_camera.y
end

function tile(x, y)
    return x | (y << 16)
end

function move(vx,vy)
    local dx = me.ticks * vx / 1000
    local dy = me.ticks * vy / 1000
    me.x = me.x + dx
    me.y = me.y + dy
end

function animation(start,count,row,time,options)
    if not me.animation.active then
        me.animation.start = start
        me.animation.row = row
        me.animation.count = count
        me.animation.time = time
        me.animation.options = options
        me.animation.clock = 0
        me.animation.active = true
    end
end

function animation_stop()
    me.animation.active = false
end

function _animation_update()
    if not me.animation.active then
        return
    end

    me.animation.clock = me.animation.clock + me.ticks

    local ftime = me.animation.time // me.animation.count
    local keyframe = me.animation.clock // ftime

    if keyframe >= me.animation.count then

        if me.animation.options & A_LOOP > 0 then
            keyframe = 0
            me.animation.clock = 0
        else
            keyframe = me.animation.count - 1
            me.animation.clock = 0
            me.animation.active = false
        end
    end

    me.texture = tile(me.animation.start + keyframe, me.animation.row)
end
