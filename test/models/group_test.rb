require "test_helper"

class GroupTest < ActiveSupport::TestCase
  test "insert at a position" do
    group = Group.insert_at(1)

    assert_equal [ groups(:fruits), group, groups(:dairy) ], Group.ordered.to_a
  end

  test "insert at a negative position puts the group first" do
    group = Group.insert_at(-1)

    assert_equal [ group, groups(:fruits), groups(:dairy) ], Group.ordered.to_a
    assert_equal [ 0, 1, 2 ], Group.ordered.pluck(:position)
  end

  test "insert at the end" do
    group = Group.insert_at(99)

    assert_equal group, Group.ordered.last
  end
end
