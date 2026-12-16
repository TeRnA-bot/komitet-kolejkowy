class_name QueueManager
extends Node
## Czysta logika kolejki: uporządkowana lista członków, indeks 0 stoi przy drzwiach.
## Tablica nigdy nie ma dziur – gdy ktoś odchodzi, wszyscy za nim przesuwają się do przodu.
## Każda zmiana emituje `queue_changed`, a widok (kontroler) animuje postacie do slotów.

signal queue_changed

var capacity: int = 24
var members: Array[QueueMember] = []


func size() -> int:
	return members.size()


func is_full() -> bool:
	return members.size() >= capacity


func has(member: QueueMember) -> bool:
	return members.has(member)


func index_of(member: QueueMember) -> int:
	return members.find(member)


func get_at(index: int) -> QueueMember:
	if index < 0 or index >= members.size():
		return null
	return members[index]


func append_member(member: QueueMember) -> bool:
	if member == null or is_full() or has(member):
		return false
	members.append(member)
	queue_changed.emit()
	return true


## Wstawia członka na `index`. Jeśli kolejka się przepełni, ostatni zostaje
## wypchnięty i zwrócony (inaczej null).
func insert_member(index: int, member: QueueMember) -> QueueMember:
	if member == null or has(member):
		return null
	members.insert(clampi(index, 0, members.size()), member)
	var overflow: QueueMember = null
	if members.size() > capacity:
		overflow = members.pop_back()
	queue_changed.emit()
	return overflow


func remove_member(member: QueueMember) -> bool:
	var index := index_of(member)
	if index < 0:
		return false
	members.remove_at(index)
	queue_changed.emit()
	return true


## Podmienia członka na innym w tym samym slocie (zmiennik, stołek).
func replace_member(old_member: QueueMember, new_member: QueueMember) -> bool:
	var index := index_of(old_member)
	if index < 0 or new_member == null or has(new_member):
		return false
	members[index] = new_member
	queue_changed.emit()
	return true


func replace_member_at(index: int, new_member: QueueMember) -> bool:
	if index < 0 or index >= members.size() or new_member == null or has(new_member):
		return false
	members[index] = new_member
	queue_changed.emit()
	return true


func swap_members(a: QueueMember, b: QueueMember) -> bool:
	var ia := index_of(a)
	var ib := index_of(b)
	if ia < 0 or ib < 0 or ia == ib:
		return false
	members[ia] = b
	members[ib] = a
	queue_changed.emit()
	return true


func move_member(member: QueueMember, new_index: int) -> bool:
	var cur := index_of(member)
	if cur < 0:
		return false
	var target := clampi(new_index, 0, members.size() - 1)
	if cur == target:
		return false
	members.remove_at(cur)
	members.insert(target, member)
	queue_changed.emit()
	return true


func get_units() -> Array[Unit]:
	var result: Array[Unit] = []
	for member in members:
		var unit := member as Unit
		if unit != null:
			result.append(unit)
	return result
