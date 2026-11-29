require "test_helper"

class CityTest < ActiveSupport::TestCase
  test "não aceita a mesma cidade no mesmo estado, nem com maiúscula diferente" do
    duplicada = City.new(name: "maringá", state: "PR")   # a fixture já tem "Maringá/PR"

    assert_not duplicada.valid?
    assert_includes duplicada.errors[:name], "has already been taken"
  end

  test "aceita o mesmo nome em outro estado" do
    assert City.new(name: "Maringá", state: "SP").valid?
  end
end
