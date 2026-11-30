require "test_helper"

# RN-C09: histórico das buscas do cliente.
class SearchHistoryTest < ActiveSupport::TestCase
  test "grava os critérios da busca do cliente" do
    history = SearchHistory.record(client_id: "maria", criteria: { city_id: 1, vibes: [ 13 ] })

    assert_equal "maria", history.client_id
    assert_equal({ "city_id" => 1, "vibes" => [ 13 ] }, history.reload.criteria)
  end

  test "sem client_id não grava nada" do
    assert_no_difference "SearchHistory.count" do
      assert_nil SearchHistory.record(client_id: nil, criteria: { city_id: 1 })
    end
  end

  test "mantém só as 50 buscas mais recentes de cada cliente" do
    51.times { |i| SearchHistory.record(client_id: "maria", criteria: { busca: i }) }
    SearchHistory.record(client_id: "lucas", criteria: { busca: 0 })

    assert_equal 50, SearchHistory.for_client("maria").count
    assert_equal 1, SearchHistory.for_client("lucas").count   # o limite é por cliente
    assert_not SearchHistory.for_client("maria").exists?([ "json_extract(criteria, '$.busca') = 0" ])
  end
end
