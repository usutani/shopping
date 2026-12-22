require "test_helper"

class PurchasesControllerTest < ActionDispatch::IntegrationTest
  setup { Purchase.delete_all }

  test "index groups purchases by day in Tokyo, newest first" do
    Purchase.create!(item_name: "卵", created_at: Time.utc(2026, 12, 21, 0, 5))
    Purchase.create!(item_name: "牛乳", created_at: Time.utc(2026, 12, 21, 15, 0))
    Purchase.create!(item_name: "りんご", created_at: Time.utc(2026, 12, 21, 14, 59))

    get purchases_path

    assert_response :success
    assert_select "title", "履歴 | 買い物メモ"
    assert_equal [
      [ "2026年12月22日（火）", [ "牛乳 0:00" ] ],
      [ "2026年12月21日（月）", [ "りんご 23:59", "卵 9:05" ] ]
    ], css_select("section").map { |day| [ day.at("h2").text, day.css("li").map { |li| li.text.squish } ] }
    assert_select ".empty-state", 0
  end

  test "index without purchases" do
    get purchases_path

    assert_response :success
    assert_select ".empty-state", text: "買った品物がここに残ります。"
    assert_select "section", 0
  end
end
