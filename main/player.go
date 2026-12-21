components {
  id: "player"
  component: "/main/player.script"
}
embedded_components {
  id: "camera"
  type: "camera"
  data: "aspect_ratio: 1.777778\n"
  "fov: 1.0472\n"
  "near_z: 0.2\n"
  "far_z: 1400.0\n"
  "orthographic_projection: 0\n"
  ""
}
embedded_components {
  id: "bullet_factory"
  type: "factory"
  data: "prototype: \"/main/bullet.go\"\n"
  ""
}
embedded_components {
  id: "kc_bullet_factory"
  type: "factory"
  data: "prototype: \"/main/kc_bullet.go\"\n"
  ""
}
embedded_components {
  id: "marker_factory"
  type: "factory"
  data: "prototype: \"/main/marker.go\"\n"
  ""
}
embedded_components {
  id: "gib_factory"
  type: "factory"
  data: "prototype: \"/main/gib_sphere.go\"\n"
  ""
}
embedded_components {
  id: "sfx_fire"
  type: "sound"
  data: "sound: \"/assets/sounds/fire.wav\"\n"
  "gain: 0.75\n"
  ""
}
embedded_components {
  id: "sfx_enemy_fire"
  type: "sound"
  data: "sound: \"/assets/sounds/enemy_shot_sound.wav\"\n"
  "gain: 0.85\n"
  ""
}
embedded_components {
  id: "sfx_hit_target"
  type: "sound"
  data: "sound: \"/assets/sounds/hit_target.wav\"\n"
  "gain: 0.85\n"
  ""
}
embedded_components {
  id: "sfx_hit_bullseye"
  type: "sound"
  data: "sound: \"/assets/sounds/hit_bullseye.wav\"\n"
  "gain: 0.9\n"
  ""
}
embedded_components {
  id: "sfx_heartbeat"
  type: "sound"
  data: "sound: \"/assets/sounds/heartbeat.wav\"\n"
  "gain: 0.85\n"
  ""
}
embedded_components {
  id: "sfx_inhale"
  type: "sound"
  data: "sound: \"/assets/sounds/inhale.wav\"\n"
  "gain: 0.8\n"
  ""
}
embedded_components {
  id: "sfx_grunt"
  type: "sound"
  data: "sound: \"/assets/sounds/grunt.wav\"\n"
  "gain: 0.9\n"
  ""
}
embedded_components {
  id: "dust_factory"
  type: "factory"
  data: "prototype: \"/main/dust_puff.go\"\n"
  ""
}
embedded_components {
  id: "spark_factory"
  type: "factory"
  data: "prototype: \"/main/spark_sprite.go\"\n"
  ""
}
embedded_components {
  id: "dust_fx_factory"
  type: "factory"
  data: "prototype: \"/main/dust_fx.go\"\n"
  ""
}
embedded_components {
  id: "spark_fx_factory"
  type: "factory"
  data: "prototype: \"/main/spark_fx.go\"\n"
  ""
}
embedded_components {
  id: "blood_fx_factory"
  type: "factory"
  data: "prototype: \"/main/blood_fx.go\"\n"
  ""
}
embedded_components {
  id: "blood_decal_factory"
  type: "factory"
  data: "prototype: \"/main/blood_decal.go\"\n"
  ""
}
embedded_components {
  id: "muzzle_fx_factory"
  type: "factory"
  data: "prototype: \"/main/muzzle_fx.go\"\n"
  ""
}
embedded_components {
  id: "sfx_hit_ground"
  type: "sound"
  data: "sound: \"/assets/sounds/hit_ground.wav\"\n"
  "gain: 0.45\n"
  ""
}
embedded_components {
  id: "sfx_reload"
  type: "sound"
  data: "sound: \"/assets/sounds/reload.wav\"\n"
  "gain: 0.85\n"
  ""
}
embedded_components {
  id: "sfx_dry_fire"
  type: "sound"
  data: "sound: \"/assets/sounds/dry_fire.wav\"\n"
  "gain: 0.7\n"
  ""
}
embedded_components {
  id: "sfx_whiz"
  type: "sound"
  data: "sound: \"/assets/sounds/whiz.wav\"\n"
  "gain: 0.85\n"
  ""
}
embedded_components {
  id: "sfx_hit_wall"
  type: "sound"
  data: "sound: \"/assets/sounds/hit_wall.wav\"\n"
  "gain: 0.85\n"
  ""
}
