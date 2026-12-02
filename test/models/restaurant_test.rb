require "test_helper"

class RestaurantTest < ActiveSupport::TestCase
  # RN-E05: quem entra na busca
  test "eligible inclui restaurante aprovado, com preço, vibe e ocasião" do
    assert_includes Restaurant.eligible, restaurants(:cantina)
  end

  test "eligible exclui restaurante pendente" do
    assert_not_includes Restaurant.eligible, restaurants(:pizzaria_pendente)
  end

  test "eligible exclui restaurante sem faixa de preço" do
    assert_not_includes Restaurant.eligible, restaurants(:bistro_sem_preco)
  end

  test "eligible exclui restaurante sem tag de ocasião" do
    assert_not_includes Restaurant.eligible, restaurants(:osteria)
  end

  # RF23: selo Novidade
  test "recently_approved? é verdadeiro para aprovado há menos de 30 dias" do
    assert restaurants(:cantina).recently_approved?
  end

  test "recently_approved? é falso para aprovado há mais de 30 dias" do
    assert_not restaurants(:osteria).recently_approved?
  end

  test "recently_approved? é falso para restaurante pendente" do
    assert_not restaurants(:pizzaria_pendente).recently_approved?
  end
end
