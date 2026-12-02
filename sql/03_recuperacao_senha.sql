CREATE TABLE IF NOT EXISTS recuperacoes_senha (
    usuario_id INT PRIMARY KEY,
    codigo_hash CHAR(64) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    solicitado_em DATETIME NOT NULL,
    FOREIGN KEY (usuario_id) REFERENCES usuarios(id) ON DELETE CASCADE
) ENGINE=InnoDB;
