# Restaurante  que aparece na busca do UC-C04. Só entram na busca os
# aprovados, com faixa de preço e com tags de vibe e ocasião (RN-E05)
class Restaurant < ApplicationRecord
  # Faixas de preço válidas: 1 a 4, exibidas com $ a $$$$ no front.
  PRICE_RANGES = (1..4).freeze
  # Por quanto tempo um restaurante recém-aprovado ganha o selo "Novidade" (RF23).
  NEW_PERIOD = 30.days

  enum :status, { pending: 0, approved: 1, rejected: 2 }, validate: true

  belongs_to :city
  has_many :restaurant_tags, dependent: :destroy
  has_many :tags, through: :restaurant_tags

  validates :name, presence: true
  validates :price_range, inclusion: { in: PRICE_RANGES }, allow_nil: true
  validates :average_rating, numericality: { greater_than_or_equal_to: 0, less_than_or_equal_to: 5 }

  # Restaurantes que têm pelo menos uma tag da categoria informada;
  scope :with_tag_category, ->(category) {
    where(id: RestaurantTag.where(tag_id: Tag.where(category: category)).select(:restaurant_id))
  }

  # RN-E05: só entra na busca o aprovado, com faixa de preço, vibe e ocasião.
  scope :eligible, -> {
    approved
      .where.not(price_range: nil)
      .with_tag_category(:vibe)
      .with_tag_category(:occasion)
  }

  # RF23: aprovado há menos de 30 dias ganha o selo "Novidade"
  def recently_approved?
    approved? && approved_at.present? && approved_at >= NEW_PERIOD.ago
  end
end
