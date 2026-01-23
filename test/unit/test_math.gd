extends GutTest

class TestHorizontal:
  extends GutTest
  
  func test_horizontal_with_zero_vector():
    var result := Math.horizontal(Vector3.ZERO)
    assert_eq(result, Vector3.ZERO)
  
  
  func test_horizontal():
    var input := Vector3(-3.0, 4.5, 13.0)
    var result := Math.horizontal(input)
    
    assert_eq(result, Vector3(input.x, 0.0, input.z))
    

class TestTrimPath:
  extends GutTest


  func _v(x: float, y: float, z: float) -> Vector3:
    return Vector3(x, y, z)


  func _p(points: Array[Vector3]) -> PackedVector3Array:
    return PackedVector3Array(points)


  func _assert_vec3_almost_eq(a: Vector3, b: Vector3, eps: float = 0.00001, msg: String = "") -> void:
    assert_almost_eq(a.x, b.x, eps, msg + " (x)")
    assert_almost_eq(a.y, b.y, eps, msg + " (y)")
    assert_almost_eq(a.z, b.z, eps, msg + " (z)")


  func test_trim_path_empty_returns_empty() -> void:
    var path := PackedVector3Array()
    var trimmed := Math.trim_path(path, 10.0)

    assert_eq(trimmed.size(), 0)


  func test_trim_path_single_point_returns_same_single_point() -> void:
    var path := _p([_v(1, 2, 3)])
    var trimmed := Math.trim_path(path, 10.0)

    assert_eq(trimmed.size(), 1)
    assert_eq(trimmed[0], path[0])


  func test_trim_path_max_distance_shorter_than_first_segment_interpolates() -> void:
    # Segment length in XZ: from (0,0,0) -> (10, 999, 0) is 10
    # max_distance=4 => interpolated point at x=4 (y interpolates too per your code)
    var path := _p([_v(0, 0, 0), _v(10, 999, 0)])
    var trimmed := Math.trim_path(path, 4.0)

    assert_eq(trimmed.size(), 2)
    assert_eq(trimmed[0], path[0])
    _assert_vec3_almost_eq(trimmed[1], _v(4, 399.6, 0), 0.0001, "Interpolated point should be proportional along the segment")


  func test_trim_path_exactly_equals_first_segment_length_interpolates_to_endpoint_due_to_strict_less_than() -> void:
    # Your condition is: if step + distance < max_distance:
    # If max_distance == step, it will go to else-branch and interpolate.
    # With ratio 1.0, result equals the endpoint.
    var path := _p([_v(0, 0, 0), _v(10, 50, 0)])
    var trimmed := Math.trim_path(path, 10.0)

    assert_eq(trimmed.size(), 2)
    _assert_vec3_almost_eq(trimmed[1], path[1], 0.00001, "At equality, should still end at the waypoint (via interpolation ratio 1.0)")


  func test_trim_path_spans_multiple_segments_and_stops_mid_segment() -> void:
    # path points in XZ:
    # A(0,0,0) -> B(3,0,4) length 5
    # B(3,0,4) -> C(3,0,12) length 8
    # max_distance=10 => include B (5) then go 5 into BC (5/8 of the way): z=4 + 8*(5/8)=9
    var path := _p([_v(0, 0, 0), _v(3, 0, 4), _v(3, 0, 12)])
    var trimmed := Math.trim_path(path, 10.0)

    assert_eq(trimmed.size(), 3)
    assert_eq(trimmed[0], path[0])
    assert_eq(trimmed[1], path[1])
    _assert_vec3_almost_eq(trimmed[2], _v(3, 0, 9), 0.00001, "Should stop 5 units into the second segment")


  func test_trim_path_when_max_distance_exceeds_total_returns_full_path() -> void:
    var path := _p([_v(0, 0, 0), _v(3, 0, 4), _v(3, 0, 12)])
    var total := Math.calculate_distance(path[0], path.slice(1)) # distance along the same segments
    var trimmed := Math.trim_path(path, total + 100.0)

    assert_eq(trimmed.size(), path.size())
    for i in range(path.size()):
      assert_eq(trimmed[i], path[i])


class TestSplitPathByDistance:
  extends GutTest


  func _v(x: float, y: float, z: float) -> Vector3:
    return Vector3(x, y, z)


  func _p(points: Array[Vector3]) -> PackedVector3Array:
    return PackedVector3Array(points)


  func _assert_vec3_almost_eq(a: Vector3, b: Vector3, eps: float = 0.00001, msg: String = "") -> void:
    assert_almost_eq(a.x, b.x, eps, msg + " (x)")
    assert_almost_eq(a.y, b.y, eps, msg + " (y)")
    assert_almost_eq(a.z, b.z, eps, msg + " (z)")


  func test_split_path_empty_returns_empty_pairs() -> void:
    var path := PackedVector3Array()
    var result := Math.split_path_by_distance(path, 10.0)

    assert_eq(result.size(), 2)
    assert_eq((result[0] as PackedVector3Array).size(), 0)
    assert_eq((result[1] as PackedVector3Array).size(), 0)


  func test_split_path_inf_returns_full_and_empty_remainder() -> void:
    var path := _p([_v(0, 0, 0), _v(10, 0, 0)])
    var result := Math.split_path_by_distance(path, INF)

    var actual := result[0] as PackedVector3Array
    var remainder := result[1] as PackedVector3Array

    assert_eq(actual.size(), path.size())
    assert_eq(remainder.size(), 0)
    for i in range(path.size()):
      assert_eq(actual[i], path[i])


  func test_split_path_splits_mid_first_segment_and_remainder_begins_with_same_split_point() -> void:
    var path := _p([_v(0, 0, 0), _v(10, 100, 0), _v(20, 200, 0)])
    var result := Math.split_path_by_distance(path, 4.0)

    var actual := result[0] as PackedVector3Array
    var remainder := result[1] as PackedVector3Array

    assert_eq(actual.size(), 2)
    assert_eq(remainder.size(), 3)

    var split_point := _v(4, 40, 0) # ratio 0.4, y interpolates
    _assert_vec3_almost_eq(actual[1], split_point, 0.0001, "Actual path should end at split point")
    _assert_vec3_almost_eq(remainder[0], split_point, 0.0001, "Remainder should begin at same split point")

    # Remainder continues with the original points after the segment end (includes path[1] and path[2])
    assert_eq(remainder[1], path[1])
    assert_eq(remainder[2], path[2])


  func test_split_path_splits_on_second_segment_and_remainder_continuity() -> void:
    # A->B length 5, B->C length 8. max=10 => split 5 into B->C at z=9
    var path := _p([_v(0, 0, 0), _v(3, 0, 4), _v(3, 0, 12), _v(3, 0, 20)])
    var result := Math.split_path_by_distance(path, 10.0)

    var actual := result[0] as PackedVector3Array
    var remainder := result[1] as PackedVector3Array

    assert_eq(actual.size(), 3)
    assert_eq(remainder.size(), 3)

    var split_point := _v(3, 0, 9)
    _assert_vec3_almost_eq(actual[2], split_point, 0.00001, "Actual should end at split point")
    _assert_vec3_almost_eq(remainder[0], split_point, 0.00001, "Remainder should start at split point")
    assert_eq(remainder[1], path[2])
    assert_eq(remainder[2], path[3])
