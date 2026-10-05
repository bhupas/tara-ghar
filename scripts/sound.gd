extends Node
## Stand-in until phase/sound is merged.
func play(_name: String, _at: Variant = null, _db := 0.0) -> void: pass
func step(_surface: String, _speed := 1.0) -> void: pass
func bike(_speed: float, _surface: String) -> void: pass
func mood(_name: String) -> void: pass
func loop(_name: String, _on: bool, _at: Variant = null) -> void: pass
func purr(_distance: float) -> void: pass
