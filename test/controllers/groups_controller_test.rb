require "test_helper"

class GroupsControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:one) }

  test "create moves the item into a new group" do
    assert_difference -> { Group.count }, +1 do
      post groups_path, params: { item_id: items(:banana).id, position: 1 }, as: :json
    end

    assert_response :no_content
    new_group = Group.ordered.second
    assert_equal [ items(:banana) ], new_group.items.to_a
    assert_equal [ groups(:fruits), new_group, groups(:dairy) ], Group.ordered.to_a
  end
end
