require "test_helper"

class GroupsControllerTest < ActionDispatch::IntegrationTest
  test "create moves the item into a new group" do
    assert_difference -> { Group.count }, +1 do
      post groups_path, params: { item_id: items(:banana).id, position: 1 }, as: :json
    end

    assert_response :created
    new_group = Group.ordered.second
    assert_equal new_group.id, response.parsed_body["id"]
    assert_equal [ items(:banana) ], new_group.items.to_a
    assert_equal [ groups(:fruits), new_group, groups(:dairy) ], Group.ordered.to_a
  end

  test "create with an out-of-range position" do
    post groups_path, params: { item_id: items(:banana).id, position: 99 }, as: :json

    assert_response :created
    assert_equal [ items(:banana) ], Group.ordered.last.items.to_a
  end
end
