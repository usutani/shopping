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

  test "full-width spaces around the name are stripped" do
    assert_equal "木綿　豆腐", Item.new(name: "　 木綿　豆腐　").name
    assert_not Item.new(name: "　").valid?
  end

  test "move within a group" do
    items(:banana).move_to groups(:fruits), 0

    assert_equal [ items(:banana), items(:apple) ], groups(:fruits).items.reload.to_a
  end

  test "move to another group" do
    items(:milk).move_to groups(:fruits), 1

    assert_equal [ items(:apple), items(:milk), items(:banana) ], groups(:fruits).items.reload.to_a
  end

  test "move to a negative position puts the item first" do
    items(:milk).move_to groups(:fruits), -1

    assert_equal [ items(:milk), items(:apple), items(:banana) ], groups(:fruits).items.reload.to_a
    assert_equal [ 0, 1, 2 ], groups(:fruits).items.pluck(:position)
  end

  test "move past the end puts the item last" do
    items(:apple).move_to groups(:fruits), 99

    assert_equal [ items(:banana), items(:apple) ], groups(:fruits).items.reload.to_a
    assert_equal [ 0, 1 ], groups(:fruits).items.pluck(:position)
  end

  test "moving the only item into a new group next to its own removes the old group" do
    new_group = Group.insert_at(2)
    items(:milk).move_to new_group, 0

    assert_not Group.exists?(ActiveRecord::FixtureSet.identify(:dairy))
    assert_equal [ groups(:fruits), new_group ], Group.ordered.to_a
    assert_equal [ items(:milk) ], new_group.items.to_a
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

  test "purchase when another request picks and then unpicks it" do
    item = items(:banana)
    assert_not item.picked?

    # 先に作られた Pick と衝突し、読み直す前にその Pick が消えた状況
    creations = 0
    item.define_singleton_method(:create_pick!) do |*args|
      creations += 1
      raise ActiveRecord::RecordNotUnique, "conflict" if creations == 1
      super(*args)
    end

    item.purchase!

    assert_equal 2, creations
    assert items(:banana).reload.purchased?
  end

  test "items with the same position are ordered by id" do
    items(:apple).update_column(:position, 1)

    assert_equal groups(:fruits).items.sort_by(&:id), groups(:fruits).items.reload.to_a
    assert_match(/"position" ASC, "items"."id" ASC/, groups(:fruits).items.to_sql)
  end

  test "purchase and unpurchase" do
    item = items(:apple)

    item.purchase!
    assert item.reload.purchased?

    item.unpurchase!
    assert_not item.purchased?
    assert_not item.reload.purchased?
    assert item.picked?
  end

  test "purchase is recorded with the item name" do
    freeze_time

    assert_difference -> { Purchase.count }, +1 do
      items(:banana).purchase!
    end

    assert_equal [ "バナナ", Time.current ], Purchase.last.values_at(:item_name, :created_at)
  end

  test "purchasing twice records it once" do
    assert_no_difference -> { Purchase.count } do
      items(:milk).purchase!
    end
  end

  test "purchase when another request has just purchased it" do
    item = items(:apple)
    assert_not item.purchased?

    Item.find(item.id).purchase!

    assert_no_difference -> { Purchase.count } do
      item.purchase!
    end
    assert item.reload.purchased?
  end

  test "unpurchase removes it from the history" do
    items(:milk).unpurchase!

    assert_empty Purchase.all
  end

  test "unpick keeps the history and does not carry the check over" do
    item = items(:milk)
    item.unpick!

    assert_equal [ "牛乳" ], Purchase.pluck(:item_name)

    item.pick!
    assert_not item.reload.purchased?
  end

  test "renaming keeps the name at the time of purchase" do
    items(:milk).update!(name: "低脂肪牛乳")

    assert_equal [ "牛乳" ], Purchase.pluck(:item_name)
  end

  test "destroying a purchased item keeps the history" do
    items(:milk).destroy!

    assert_equal [ "牛乳" ], Purchase.pluck(:item_name)
  end
end
