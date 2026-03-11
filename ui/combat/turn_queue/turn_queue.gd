class_name TurnQueue extends Control

var _encounter: TurnManager
var _actor_cards: Array[Control]
var _actors: Array[TurnAgent]
var _index: int = -1

@onready var _queue: VBoxContainer = $Margin/Queue


func setup(encounter: TurnManager):
  if _encounter:
    Signals.safe_disconnect(_encounter.queue_updated, _update_queue)

  _encounter = encounter
  if not _encounter:
    _index = -1
    if len(_actor_cards):
      _empty_queue()
    return

  Signals.safe_connect(_encounter.queue_updated, _update_queue)
  _update_queue()


func _update_queue():
  if not _encounter:
    return

  if len(_encounter.actors) <= 0:
    _index = -1
    if len(_actor_cards):
      _empty_queue()
    return

  _index = _encounter.current_index

  if _needs_rebuild():
    _initialize_queue()
  else:
    _refresh_queue()


func _initialize_queue():
  _empty_queue()
  _actors = (_encounter.actors.duplicate() as Array[TurnAgent])
  for i in range(len(_actors)):
    var card := Label.new()
    card.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
    card.text = _card_text(_actors[i], i)
    _actor_cards.push_back(card)
    _queue.add_child(card)


func _refresh_queue():
  for i in range(len(_actors)):
    var card := _actor_cards[i]
    if card is Label:
      card.text = _card_text(_actors[i], i)


func _needs_rebuild() -> bool:
  if len(_actors) != len(_encounter.actors):
    return true

  for i in range(len(_encounter.actors)):
    if _actors[i] != _encounter.actors[i]:
      return true
  return false


func _card_text(actor: TurnAgent, actor_index: int) -> String:
  var actor_name := "Unknown"
  if actor and actor.owner:
    actor_name = actor.owner.name

  if actor_index == _index:
    return "> " + actor_name
  return actor_name


func _empty_queue():
  for card in _actor_cards:
    card.queue_free()
  _actor_cards.clear()
  _actors.clear()
