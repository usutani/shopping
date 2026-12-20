require "test_helper"

class ItemsControllerTest < ActionDispatch::IntegrationTest
  test "index" do
    get root_path

    assert_response :success
    assert_select ".item-list__group", 2
    assert_select ".item--picked", text: /りんご/
    assert_select ".item:not(.item--picked)", text: /バナナ/
  end

  test "create" do
    assert_difference -> { Item.count }, +1 do
      post items_path, params: { item: { name: "チーズ" } }
    end

    assert_redirected_to root_path
    assert_equal groups(:dairy), Item.last.group
  end

  test "create with a blank name" do
    assert_no_difference -> { Item.count } do
      post items_path, params: { item: { name: " " } }
    end

    assert_redirected_to root_path
  end

  test "edit" do
    get edit_item_path(items(:apple))
    assert_response :success
  end

  test "update" do
    patch item_path(items(:apple)), params: { item: { name: "青りんご" } }

    assert_redirected_to root_path
    assert_equal "青りんご", items(:apple).reload.name
  end

  test "update with a blank name" do
    patch item_path(items(:apple)), params: { item: { name: " " } }

    assert_redirected_to root_path
    assert_equal "品物の名前を入力してください。", flash[:alert]
    assert_equal "りんご", items(:apple).reload.name
  end

  test "destroy" do
    assert_difference -> { Item.count }, -1 do
      delete item_path(items(:banana))
    end

    assert_redirected_to root_path
  end
end
