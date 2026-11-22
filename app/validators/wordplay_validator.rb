class WordplayValidator < ActiveModel::Validator
  def validate(record)
    case record.kind
    when "oculta"
      material = TextNormalizer.normalize(record.material.join)
      answer = TextNormalizer.normalize(record.answer)
      record.errors.add(:material, "no contiene la respuesta oculta") unless material.include?(answer)
    when "anagrama"
      material = TextNormalizer.normalize(record.material.join)
      answer   = TextNormalizer.normalize(record.answer)
      record.errors.add(:material, "no tiene las mismas letras que la respuesta") unless material.chars.sort == answer.chars.sort
    when "iniciales"
      letters = record.material.join(" ").split.map { |palabra| TextNormalizer.normalize(palabra)[0] }.join
      answer  = TextNormalizer.normalize(record.answer)
      record.errors.add(:material, "las iniciales no forman la respuesta") unless letters == answer
    when "finales"
      letters = record.material.join(" ").split.map { |palabra| TextNormalizer.normalize(palabra)[-1] }.join
      answer  = TextNormalizer.normalize(record.answer)
      record.errors.add(:material, "las letras finales no forman la respuesta") unless letters == answer
    end
  end
end
