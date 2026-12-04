class_name BreakBurst
extends CPUParticles2D
## One-shot debris when a block breaks. Frees itself when done.


func burst(color: Color) -> void:
	self.color = color
	emitting = true
	finished.connect(queue_free)
