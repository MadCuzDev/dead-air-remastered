extends SceneTree

class Player extends "res://main.gd":
 var bot
 func control():
  if bot.has_method("input_for"):return bot.input_for()
  return BLANK
 func save():
  pass

func _initialize():
 var m=Player.new()
 m.name="Station"
 m.bot=load("res://../qa/"+OS.get_cmdline_user_args()[1]+".gd").new()
 root.add_child(m)
 m.call_deferred("add_child",m.bot)

func _process(_dt):
 return false
