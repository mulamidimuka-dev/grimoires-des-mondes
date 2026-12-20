extends Control
signal direction_changed(value: Vector2)
var _touch_index := -1
var _vector := Vector2.ZERO
var _radius := 55.0

func _ready() -> void:
    custom_minimum_size = Vector2(150, 150)
    size = Vector2(150, 150)
    mouse_filter = Control.MOUSE_FILTER_STOP

func _gui_input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed and _touch_index == -1:
            _touch_index = event.index
            _update_vector(event.position)
        elif not event.pressed and event.index == _touch_index:
            _touch_index = -1
            _set_vector(Vector2.ZERO)
    elif event is InputEventScreenDrag and event.index == _touch_index:
        _update_vector(event.position)
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        _set_vector(Vector2.ZERO) if not event.pressed else _update_vector(event.position)
    elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
        _update_vector(event.position)

func _update_vector(pos: Vector2) -> void:
    _set_vector(((pos - size * 0.5).limit_length(_radius)) / _radius)

func _set_vector(value: Vector2) -> void:
    _vector = value
    direction_changed.emit(value)
    queue_redraw()

func _draw() -> void:
    var center := size * 0.5
    draw_circle(center, _radius + 7.0, Color(0.025, 0.045, 0.075, 0.58))
    draw_arc(center, _radius, 0.0, TAU, 64, Color(0.8, 0.86, 0.95, 0.65), 2.0)
    draw_circle(center + _vector * _radius, 24.0, Color("#d9b66f"))
    draw_arc(center + _vector * _radius, 24.0, 0.0, TAU, 40, Color("#fff0c8"), 2.0)
