require "test_helper"

class ItemTest < ActiveSupport::TestCase
  test "new items are appended to the last group" do
    item = Item.create!(name: "チーズ")

    assert_equal groups(:dairy), item.group
    assert_equal 1, item.position
  end

  test "first item creates a group" do
    Group.destroy_all

    assert_difference -> { Group.count }, +1 do
      Item.create!(name: "卵")
    end
  end

  test "name is stripped and required" do
    assert_equal "卵", Item.new(name: "  卵 ").name
    assert_not Item.new(name: "  ").valid?
  end

  test "move within a group" do
    items(:banana).move_to groups(:fruits), 0

    assert_equal [ items(:banana), items(:apple) ], groups(:fruits).items.reload.to_a
  end

  test "move to another group" do
    items(:milk).move_to groups(:fruits), 1

    assert_equal [ items(:apple), items(:milk), items(:banana) ], groups(:fruits).items.reload.to_a
  end

  test "moving the last item out removes the empty group" do
    items(:milk).move_to groups(:fruits), 0

    assert_not Group.exists?(ActiveRecord::FixtureSet.identify(:dairy))
  end

  test "destroying the last item removes the empty group" do
    items(:milk).destroy!

    assert_not Group.exists?(ActiveRecord::FixtureSet.identify(:dairy))
  end

  test "pick and unpick" do
    item = items(:banana)

    item.pick!
    assert item.reload.picked?

    item.unpick!
    assert_not item.reload.picked?
  end

  test "pick when another request has just picked it" do
    item = items(:banana)
    assert_not item.picked?

    other = Pick.create!(item_id: item.id)

    assert_no_difference -> { Pick.count } do
      assert_equal other, item.pick!
    end
  end

  test "purchase and unpurchase" do
    item = items(:apple)

    item.purchase!
    assert item.reload.purchased?

    item.unpurchase!
    assert_not item.reload.purchased?
    assert item.picked?
  end
end
