/atom/movable/screen/plane_master/game_world_upper
	name = "upper game world plane master"
	plane = GAME_PLANE_UPPER
	blend_mode = BLEND_OVERLAY

// Mojave's GAME_PLANE is the same number as DD's SEETHROUGH_PLANE, whose master ignored clicks. Vehicle hulls, open gates
// and wall mounts are on it and need them, so the see-through overlays go click-through themselves instead.
/atom/movable/screen/plane_master/seethrough
	mouse_opacity = MOUSE_OPACITY_ICON

/atom/movable/screen/plane_master/game_world_above
	name = "above game world plane master"
	plane = ABOVE_GAME_PLANE
	blend_mode = BLEND_OVERLAY

/atom/movable/screen/plane_master/displacement_maps
	name = "displacement maps plane"
	plane = DISPLACEMENT_MAP_PLANE
	alpha = 0
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	render_relay_plane = null
