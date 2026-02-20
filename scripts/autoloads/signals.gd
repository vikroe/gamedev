extends Node

func was_interrupted(signal_result: Dictionary) -> bool:
  return signal_result.get('interrupted', false)
