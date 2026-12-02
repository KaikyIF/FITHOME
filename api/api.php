<?php
declare(strict_types=1);

header('Content-Type: application/json; charset=utf-8');
header('Cache-Control: no-store');

// Configuração de CORS para o Flutter Web.
$origem = $_SERVER['HTTP_ORIGIN'] ?? '';
$origensPermitidas = array_map(
    'trim',
    explode(',', getenv('FITHOME_ORIGENS_WEB') ?: '')
);

header('Vary: Origin');

if ($origem !== '' && in_array($origem, $origensPermitidas, true)) {
    header('Access-Control-Allow-Origin: ' . $origem);
    header('Access-Control-Allow-Methods: POST, OPTIONS');
    header('Access-Control-Allow-Headers: Content-Type');
}

if (($_SERVER['REQUEST_METHOD'] ?? '') === 'OPTIONS') {
    if ($origem !== '' && in_array($origem, $origensPermitidas, true)) {
        http_response_code(204);
    } else {
        http_response_code(403);
    }
    exit;
}

// Objetivos disponíveis no aplicativo.
const OBJETIVOS = [
    'Perder Peso' => 'emagrecimento',
    'Ganhar Massa' => 'hipertrofia',
    'Melhorar Saúde' => 'saude',
    'Ganhar Flexibilidade' => 'flexibilidade',
    'Ganhar Resistência' => 'condicionamento',
    'Outro' => 'outro',
];

// Níveis de experiência.
const NIVEIS = [
    'Iniciante' => 'iniciante',
    'Intermediário' => 'intermediario',
    'Avançado' => 'avancado',
];

// Condições de saúde disponíveis.
const CONDICOES = [
    'Nenhuma',
    'Problemas cardíacos',
    'Diabetes',
    'Pressão alta',
    'Problemas articulares',
    'Problemas respiratórios',
    'Gravidez',
    'Lesão recente',
];

// Retorna uma resposta JSON.
function responder(int $estado, array $corpo): never
{
    http_response_code($estado);
    echo json_encode(
        $corpo,
        JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR
    );
    exit;
}

// Resposta para campos inválidos.
function responderCampoInvalido(string $mensagem): never
{
    responder(422, ['erro' => $mensagem]);
}

// Validação das medidas.
function validarMedida(
    array $entrada,
    string $chave,
    float $minimo,
    float $maximo,
    string $mensagem
): float {
    $valor = $entrada[$chave] ?? null;

    if (!is_int($valor) && !is_float($valor)) {
        responderCampoInvalido($mensagem);
    }

    if (
        !is_finite((float) $valor) ||
        $valor < $minimo ||
        $valor > $maximo
    ) {
        responderCampoInvalido($mensagem);
    }

    return round($valor, 2);
}

// Conexão com o MySQL pelo Docker.
function conectarBanco(): PDO
{
    $servidor = getenv('DB_HOST') ?: '127.0.0.1';
    $porta = getenv('DB_PORT') ?: '3306';
    $nome = getenv('DB_NAME') ?: 'fithome';
    $usuario = getenv('DB_USER');
    $senhaBanco = getenv('DB_PASSWORD');

    if ($usuario === false || $senhaBanco === false) {
        throw new RuntimeException(
            'Configure DB_USER e DB_PASSWORD no servidor.'
        );
    }

    return new PDO(
        "mysql:host=$servidor;port=$porta;dbname=$nome;charset=utf8mb4",
        $usuario,
        $senhaBanco,
        [
            PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_EMULATE_PREPARES => false,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
        ]
    );
}

// Busca os dados do usuário no banco.
function buscarConta(PDO $banco, int $id): array
{
    $consulta = $banco->prepare('
        SELECT
            u.id,
            u.email,
            p.nome_completo,
            p.altura_cm,
            p.peso_atual_kg,
            a.idade_anos,
            a.imc,
            a.objetivo,
            a.nivel_experiencia,
            a.condicoes_saude
        FROM usuarios u
        LEFT JOIN perfis_usuario p
            ON p.usuario_id = u.id
        LEFT JOIN avaliacoes_iniciais a
            ON a.id = (
                SELECT ai.id
                FROM avaliacoes_iniciais ai
                WHERE ai.usuario_id = u.id
                ORDER BY ai.avaliado_em DESC, ai.id DESC
                LIMIT 1
            )
        WHERE u.id = ?
    ');

    $consulta->execute([$id]);
    $linha = $consulta->fetch();

    if (!$linha) {
        responder(404, ['erro' => 'Usuário não encontrado.']);
    }

    return [
        'id' => (int) $linha['id'],
        'nome' => $linha['nome_completo'] ?? '',
        'email' => $linha['email'],
        'idade' => $linha['idade_anos'] === null
            ? null : (int) $linha['idade_anos'],
        'altura' => $linha['altura_cm'] === null
            ? null : (float) $linha['altura_cm'],
        'peso' => $linha['peso_atual_kg'] === null
            ? null : (float) $linha['peso_atual_kg'],
        'imc' => $linha['imc'] === null
            ? null : (float) $linha['imc'],
        'objetivo' => array_search(
            $linha['objetivo'],
            OBJETIVOS,
            true
        ) ?: 'Perder Peso',
        'nivel' => array_search(
            $linha['nivel_experiencia'],
            NIVEIS,
            true
        ) ?: 'Iniciante',
        'condicoes_saude' => $linha['condicoes_saude'] === null
            ? []
            : json_decode(
                $linha['condicoes_saude'],
                true,
                512,
                JSON_THROW_ON_ERROR
            ),
    ];
}

function validarPerfil(array $entrada): array
{
    $nome = is_string($entrada['nome'] ?? null)
        ? trim($entrada['nome'])
        : '';

    if (!preg_match('/\A.{1,120}\z/u', $nome)) {
        responderCampoInvalido(
            'Informe um nome com até 120 caracteres.'
        );
    }

    $idade = $entrada['idade'] ?? null;

    if (!is_int($idade) || $idade < 1 || $idade > 120) {
        responderCampoInvalido(
            'Informe uma idade entre 1 e 120 anos.'
        );
    }

    $altura = validarMedida(
        $entrada,
        'altura',
        30,
        300,
        'Informe uma altura entre 30 e 300 cm.'
    );

    $peso = validarMedida(
        $entrada,
        'peso',
        1,
        999.99,
        'Informe um peso entre 1 e 999,99 kg.'
    );

    $objetivo = $entrada['objetivo'] ?? null;
    $nivel = $entrada['nivel'] ?? null;

    if (
        !is_string($objetivo) ||
        !isset(OBJETIVOS[$objetivo]) ||
        !is_string($nivel) ||
        !isset(NIVEIS[$nivel])
    ) {
        responderCampoInvalido(
            'Selecione um objetivo e um nível válidos.'
        );
    }

    $condicoes = $entrada['condicoes_saude'] ?? null;

    if (
        !is_array($condicoes) ||
        !array_is_list($condicoes) ||
        count($condicoes) < 1 ||
        count($condicoes) > count(CONDICOES) ||
        (
            count($condicoes) > 1 &&
            in_array('Nenhuma', $condicoes, true)
        )
    ) {
        responderCampoInvalido(
            'Selecione condições de saúde válidas ou marque Nenhuma.'
        );
    }

    foreach ($condicoes as $condicao) {
        if (!in_array($condicao, CONDICOES, true)) {
            responderCampoInvalido(
                'Selecione uma condição de saúde válida.'
            );
        }
    }

    $condicoesJson = json_encode(
        array_values(array_unique($condicoes)),
        JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR
    );

    // Calcula o IMC.
    $imc = round(
        $peso / (($altura / 100) ** 2),
        2
    );

    return [$nome, $idade, $altura, $peso, $imc, OBJETIVOS[$objetivo], NIVEIS[$nivel], $condicoesJson];
}

// Cadastro de novos usuários.
function cadastrar(
    PDO $banco,
    array $entrada,
    string $email,
    string $senha
): never {
    if (preg_match_all('/./us', $senha) < 6) {
        responderCampoInvalido(
            'A senha precisa ter pelo menos 6 caracteres.'
        );
    }

    [$nome, $idade, $altura, $peso, $imc, $objetivo, $nivel, $condicoesJson] =
        validarPerfil($entrada);

    // Protege a senha com bcrypt.
    $hash = password_hash($senha, PASSWORD_BCRYPT);

    // Inicia a transação.
    $banco->beginTransaction();

    try {
        // Cadastra a conta.
        $banco->prepare('
            INSERT INTO usuarios
                (email, senha_hash, algoritmo_senha)
            VALUES (?, ?, ?)
        ')->execute([
            $email,
            $hash,
            'bcrypt'
        ]);

        $id = (int) $banco->lastInsertId();

        // Cadastra o perfil.
        $banco->prepare('
            INSERT INTO perfis_usuario
                (usuario_id, nome_completo, altura_cm, peso_atual_kg)
            VALUES (?, ?, ?, ?)
        ')->execute([
            $id,
            $nome,
            $altura,
            $peso
        ]);

        // Salva a avaliação inicial.
        $banco->prepare('
            INSERT INTO avaliacoes_iniciais
                (
                    usuario_id,
                    idade_anos,
                    imc,
                    objetivo,
                    nivel_experiencia,
                    condicoes_saude,
                    peso_inicial_kg
                )
            VALUES (?, ?, ?, ?, ?, ?, ?)
        ')->execute([
            $id,
            $idade,
            $imc,
            $objetivo,
            $nivel,
            $condicoesJson,
            $peso
        ]);

        $resultado = buscarConta($banco, $id);

        $banco->commit();

    } catch (Throwable $erro) {
        if ($banco->inTransaction()) {
            $banco->rollBack();
        }

        if (
            $erro instanceof PDOException &&
            ($erro->errorInfo[1] ?? null) === 1062
        ) {
            responder(409, [
                'erro' => 'Este e-mail já está cadastrado. Volte ao login para entrar.'
            ]);
        }

        throw $erro;
    }

    responder(201, ['usuario' => $resultado]);
}

function atualizarPerfil(PDO $banco, array $entrada, int $id, string $emailAtual): never
{
    [$nome, $idade, $altura, $peso, $imc, $objetivo, $nivel, $condicoesJson] =
        validarPerfil($entrada);
    $email = is_string($entrada['novo_email'] ?? null)
        ? strtolower(trim($entrada['novo_email']))
        : '';
    if (strlen($email) > 190 || !filter_var($email, FILTER_VALIDATE_EMAIL)) {
        responderCampoInvalido('Informe um novo e-mail válido.');
    }

    try {
        if ($email !== $emailAtual) {
            $banco->prepare('UPDATE usuarios SET email = ? WHERE id = ?')
                ->execute([$email, $id]);
        }
        $banco->prepare('
            INSERT INTO perfis_usuario
                (usuario_id, nome_completo, altura_cm, peso_atual_kg)
            VALUES (?, ?, ?, ?)
            ON DUPLICATE KEY UPDATE nome_completo = ?, altura_cm = ?, peso_atual_kg = ?
        ')->execute([$id, $nome, $altura, $peso, $nome, $altura, $peso]);

        $avaliacao = $banco->prepare('
            SELECT id FROM avaliacoes_iniciais WHERE usuario_id = ?
            ORDER BY avaliado_em DESC, id DESC LIMIT 1 FOR UPDATE
        ');
        $avaliacao->execute([$id]);
        $avaliacaoId = $avaliacao->fetchColumn();
        if ($avaliacaoId === false) {
            $banco->prepare('
                INSERT INTO avaliacoes_iniciais
                    (idade_anos, imc, objetivo, nivel_experiencia, condicoes_saude, usuario_id, peso_inicial_kg)
                VALUES (?, ?, ?, ?, ?, ?, ?)
            ')->execute([$idade, $imc, $objetivo, $nivel, $condicoesJson, $id, $peso]);
        } else {
            $banco->prepare('
                UPDATE avaliacoes_iniciais
                SET idade_anos = ?, imc = ?, objetivo = ?, nivel_experiencia = ?, condicoes_saude = ?
                WHERE id = ?
            ')->execute([$idade, $imc, $objetivo, $nivel, $condicoesJson, $avaliacaoId]);
        }

        $conta = buscarConta($banco, $id);
        $banco->commit();
    } catch (Throwable $erro) {
        if ($banco->inTransaction()) {
            $banco->rollBack();
        }
        if ($erro instanceof PDOException && ($erro->errorInfo[1] ?? null) === 1062) {
            responder(409, ['erro' => 'Este e-mail já está em uso.']);
        }
        throw $erro;
    }
    responder(200, ['usuario' => $conta]);
}

function solicitarRecuperacao(PDO $banco, string $email): never
{
    $remetente = getenv('FITHOME_RECUPERACAO_REMETENTE') ?: '';
    if (!filter_var($remetente, FILTER_VALIDATE_EMAIL)) {
        responder(503, ['erro' => 'O envio de e-mails está indisponível.']);
    }

    $banco->beginTransaction();
    $consulta = $banco->prepare('
        SELECT id, senha_hash, email FROM usuarios
        WHERE email = ? AND ativo = 1 FOR UPDATE
    ');
    $consulta->execute([$email]);
    $conta = $consulta->fetch();

    if ($conta) {
        $intervalo = $banco->prepare('
            SELECT 1 FROM recuperacoes_senha
            WHERE usuario_id = ? AND solicitado_em > UTC_TIMESTAMP() - INTERVAL 1 MINUTE
        ');
        $intervalo->execute([$conta['id']]);

        if (!$intervalo->fetchColumn()) {
            $codigo = bin2hex(random_bytes(16));
            $hash = hash_hmac('sha256', $codigo, $conta['senha_hash']);
            $banco->prepare('
                INSERT INTO recuperacoes_senha (usuario_id, codigo_hash, solicitado_em)
                VALUES (?, ?, UTC_TIMESTAMP())
                ON DUPLICATE KEY UPDATE codigo_hash = ?, solicitado_em = UTC_TIMESTAMP()
            ')->execute([$conta['id'], $hash, $hash]);
        }
    }

    $banco->commit();

    if (isset($codigo) && !mail(
        $conta['email'],
        'FitHome - Recuperacao de senha',
        "Seu código de recuperação é:\n\n$codigo\n\nO código expira em 15 minutos.",
        ['From' => $remetente, 'Content-Type' => 'text/plain; charset=UTF-8']
    )) {
        error_log('FitHome API: falha no envio do e-mail de recuperação.');
    }

    responder(200, ['ok' => true]);
}

function redefinirSenha(PDO $banco, array $entrada, string $email): never
{
    $codigo = $entrada['codigo'] ?? null;
    $senha = $entrada['nova_senha'] ?? null;
    if (!is_string($codigo) || !preg_match('/\A[0-9a-f]{32}\z/i', $codigo)) {
        responderCampoInvalido('Informe o código recebido por e-mail.');
    }
    if (!is_string($senha) || strlen($senha) > 72 || str_contains($senha, "\0") ||
        preg_match_all('/./us', $senha) < 6) {
        responderCampoInvalido('Use pelo menos 6 caracteres e até 72 bytes.');
    }

    $banco->beginTransaction();
    $consulta = $banco->prepare('
        SELECT id, senha_hash FROM usuarios WHERE email = ? AND ativo = 1 FOR UPDATE
    ');
    $consulta->execute([$email]);
    $conta = $consulta->fetch();

    if ($conta) {
        $codigoGuardado = $banco->prepare('
            SELECT codigo_hash FROM recuperacoes_senha
            WHERE usuario_id = ? AND solicitado_em > UTC_TIMESTAMP() - INTERVAL 15 MINUTE
        ');
        $codigoGuardado->execute([$conta['id']]);
        $hash = $codigoGuardado->fetchColumn();
        if (is_string($hash) && hash_equals(
            $hash,
            hash_hmac('sha256', strtolower($codigo), $conta['senha_hash'])
        )) {
            $banco->prepare("UPDATE usuarios SET senha_hash = ?, algoritmo_senha = 'bcrypt' WHERE id = ?")
                ->execute([password_hash($senha, PASSWORD_BCRYPT), $conta['id']]);
            $banco->prepare('DELETE FROM recuperacoes_senha WHERE usuario_id = ?')
                ->execute([$conta['id']]);
            $banco->commit();
            responder(200, ['ok' => true]);
        }
    }

    $banco->rollBack();
    responderCampoInvalido('Código inválido ou expirado.');
}

// A API aceita apenas POST.
if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST') {
    header('Allow: POST');
    responder(405, ['erro' => 'Use POST.']);
}

// Identifica a ação solicitada.
$acao = $_GET['acao'] ?? '';

if (!in_array($acao, ['cadastro', 'login', 'atualizar_perfil', 'alterar_senha',
    'solicitar_recuperacao', 'redefinir_senha'], true)) {
    responder(404, ['erro' => 'Ação não encontrada.']);
}

try {
    // Recebe os dados JSON do Flutter.
    $corpo = file_get_contents(
        'php://input',
        false,
        null,
        0,
        16385
    );

    if ($corpo === false || strlen($corpo) > 16384) {
        responder(413, [
            'erro' => 'Requisição muito grande.'
        ]);
    }

    try {
        $entrada = json_decode(
            $corpo,
            true,
            16,
            JSON_THROW_ON_ERROR
        );
    } catch (JsonException) {
        responder(400, [
            'erro' => 'Envie um JSON válido.'
        ]);
    }

    if (!is_array($entrada) || array_is_list($entrada)) {
        responder(400, [
            'erro' => 'Envie um objeto JSON.'
        ]);
    }

    // Valida o e-mail.
    $email = is_string($entrada['email'] ?? null)
        ? strtolower(trim($entrada['email']))
        : '';

    $senha = $entrada['senha'] ?? null;

    if (
        strlen($email) > 190 ||
        !filter_var($email, FILTER_VALIDATE_EMAIL)
    ) {
        responderCampoInvalido(
            'Informe um e-mail válido.'
        );
    }

    if ($acao === 'solicitar_recuperacao') {
        solicitarRecuperacao(conectarBanco(), $email);
    }

    if ($acao === 'redefinir_senha') {
        redefinirSenha(conectarBanco(), $entrada, $email);
    }

    if (
        !is_string($senha) ||
        $senha === '' ||
        strlen($senha) > 72 ||
        str_contains($senha, "\0")
    ) {
        responderCampoInvalido(
            'Informe uma senha válida de até 72 bytes.'
        );
    }

    $novaSenha = $entrada['nova_senha'] ?? null;
    if ($acao === 'alterar_senha' && (
        !is_string($novaSenha) ||
        strlen($novaSenha) > 72 ||
        str_contains($novaSenha, "\0") ||
        preg_match_all('/./us', $novaSenha) < 6 ||
        $novaSenha === $senha
    )) {
        responderCampoInvalido('Informe uma senha diferente da atual, com pelo menos 6 caracteres e até 72 bytes.');
    }

    // Conecta ao MySQL.
    $banco = conectarBanco();

    // Executa o cadastro.
    if ($acao === 'cadastro') {
        cadastrar($banco, $entrada, $email, $senha);
    }

    $editando = $acao !== 'login';
    if ($editando) {
        $banco->beginTransaction();
    }
    // Confirma as credenciais antes de ler ou editar o perfil.
    $consulta = $banco->prepare('
        SELECT id, senha_hash, ativo
        FROM usuarios
        WHERE email = ?
    ' . ($editando ? ' FOR UPDATE' : ''));

    $consulta->execute([$email]);

    $usuario = $consulta->fetch();

    if (
        !$usuario ||
        (int) $usuario['ativo'] !== 1 ||
        !password_verify(
            $senha,
            $usuario['senha_hash']
        )
    ) {
        if ($editando) {
            $banco->rollBack();
        }
        responder(401, [
            'erro' => 'E-mail ou senha inválidos.'
        ]);
    }

    if ($acao === 'alterar_senha') {
        $id = (int) $usuario['id'];
        $conta = buscarConta($banco, $id);
        $banco->prepare('
            UPDATE usuarios SET senha_hash = ?, algoritmo_senha = ? WHERE id = ?
        ')->execute([password_hash($novaSenha, PASSWORD_BCRYPT), 'bcrypt', $id]);
        $banco->commit();
        responder(200, ['usuario' => $conta]);
    }

    if ($editando) {
        atualizarPerfil($banco, $entrada, (int) $usuario['id'], $email);
    }

    // Retorna os dados do usuário autenticado.
    responder(200, [
        'usuario' => buscarConta(
            $banco,
            (int) $usuario['id']
        )
    ]);

} catch (Throwable $erro) {
    if (isset($banco) && $banco->inTransaction()) {
        $banco->rollBack();
    }
    error_log(
        'FitHome API: ' .
        get_class($erro) .
        ' (' . $erro->getCode() . ')'
    );

    responder(500, [
        'erro' => 'Não foi possível acessar o FitHome. Tente novamente.'
    ]);
}
