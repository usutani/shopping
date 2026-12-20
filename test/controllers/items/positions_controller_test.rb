require "test_helper"

class Items::PositionsControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:one) }

  test "update" do
    patch item_position_path(items(:milk)), params: { group_id: groups(:fruits).id, position: 0 }, as: :json

    assert_response :no_content
    assert_equal [ items(:milk), items(:apple), items(:banana) ], groups(:fruits).items.reload.to_a
    assert_not Group.exists?(ActiveRecord::FixtureSet.identify(:dairy))
  end
end
