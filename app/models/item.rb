class Item < ApplicationRecord
  include Pickable, Positioned

  belongs_to :group

  # strip は全角スペースを取り除かないので、[[:space:]] で指定する
  normalizes :name, with: ->(name) { name.gsub(/\A[[:space:]]+|[[:space:]]+\z/, "") }
  validates :name, presence: true
end
