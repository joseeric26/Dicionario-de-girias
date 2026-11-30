package com.trabalho.contribuicoes;

import java.util.List;

import org.springframework.data.domain.Sort;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface ContribuicaoRepository extends JpaRepository<Contribuicao, Long> {

    List<Contribuicao> findByGiriaNormalizada(String termo, Sort ordem);

    @Query("select c from Contribuicao c where locate(:termo, c.giriaNormalizada) > 0")
    List<Contribuicao> buscarTrecho(@Param("termo") String termo, Sort ordem);
}
