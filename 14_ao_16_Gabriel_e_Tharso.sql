/*Gabriel e Tharso*/

/*14*/

SELECT 
Cidade.UF,
Cidade.Descricao,
COUNT(DISTINCT Cliente.ClienteID) As qntd_cliente
FROM EnderecoCliente
Inner Join Cliente
On EnderecoCliente.ClienteID= Cliente.ClienteID
Inner Join Cidade
On Cidade.CidadeID = EnderecoCliente.CidadeID
Group By Cidade.UF, Cidade.Descricao

/*
Escolhemos a CTE pois é uma quary temporária que organiza a quary, podendo separar ela em vários
pedaços onde cada pedaço resolve um assunto diferente, por exemplo, quebramos ela pra poder fazer o cálculo,
pra filtrar e fazer outros critérios.
A CTE também foi escolhida pois ela permite tratar separadamente cada etapa do problema, como por exemplo 
no nosso código, junção da tabela, cálculo, aplicação de regra de negócio e etc...
Para evitar duplicidade de registros e cálculos errados, utilizamos o ROW_NUMBER() para a quary mostrar
apenas um endereço por cliente, evitando múltiplas contagens. Além disso, usamos funções como o
DISTINCT para que produtos, vendas e grupos fossem contabilizados certos, sem repetir os dados.
*/

/*15*/
WITH VendasPorProduto AS (
    SELECT
        ProdutoID,
        SUM(QtdeVendida) AS qtde_vendida
    FROM VendaProduto
    GROUP BY ProdutoID
)
SELECT
    Produto.ProdutoID,
    Produto.Descricao,
    Produto.PrecoVenda,
    Produto.Estoque,
    ISNULL(VendasPorProduto.qtde_vendida, 0) AS qtde_vendida,
    CASE 
        WHEN VendasPorProduto.qtde_vendida > 0 THEN 'Produto com venda'
        ELSE 'Produto sem venda'
    END AS Situacao
FROM Produto
LEFT JOIN VendasPorProduto
    ON Produto.ProdutoID = VendasPorProduto.ProdutoID;

    /*16*/

WITH EnderecoUnico AS (
    SELECT *,
           ROW_NUMBER() OVER (PARTITION BY ClienteID ORDER BY EnderecoID DESC) AS rn
    FROM EnderecoCliente
),
Base AS (
    SELECT
        Cliente.ClienteID,
        Cliente.Nome,
        CASE 
            WHEN ClienteFisico.ClienteID IS NOT NULL THEN 'F'
            WHEN ClienteJuridico.ClienteID IS NOT NULL THEN 'J'
        END AS TipoPessoa,
        ClienteFisico.DataNascimento,
        ClienteJuridico.Fantasia,
        Cidade.UF,
        Venda.VendaID,
        VendaProduto.ProdutoID,
        Produto.GrupoID,
        VendaProduto.PrecoLiquido
    FROM Cliente 
    LEFT JOIN ClienteFisico 
        ON Cliente.ClienteID = ClienteFisico.ClienteID
    LEFT JOIN ClienteJuridico
        ON Cliente.ClienteID = ClienteJuridico.ClienteID
    JOIN EnderecoUnico 
        ON Cliente.ClienteID = EnderecoUnico.ClienteID AND EnderecoUnico.rn = 1
    JOIN Cidade
        ON EnderecoUnico.CidadeID = Cidade.CidadeID
    JOIN Venda
        ON Cliente.ClienteID = Venda.ClienteID
    JOIN VendaProduto
        ON Venda.VendaID = VendaProduto.VendaID
    JOIN Produto
        ON VendaProduto.ProdutoID = Produto.ProdutoID
),
Agregado AS (
    SELECT
        UF,
        ClienteID,
        Nome,
        TipoPessoa,
        DataNascimento,
        Fantasia,
        SUM(PrecoLiquido) AS TotalValor,
        COUNT(DISTINCT VendaID) AS QuantidadeVendas,
        COUNT(DISTINCT ProdutoID) AS QuantidadeProdutos,
        COUNT(DISTINCT GrupoID) AS QuantidadeGrupos
    FROM Base
    GROUP BY
        UF, ClienteID, Nome, TipoPessoa, DataNascimento, Fantasia
),
Filtrado AS (
    SELECT *
    FROM Agregado
    WHERE QuantidadeVendas >= 2
      AND QuantidadeGrupos >= 2
),
Ranqueado AS (
    SELECT *,
        ROW_NUMBER() OVER (
            PARTITION BY UF
            ORDER BY 
                TotalValor DESC,
                QuantidadeVendas DESC,
                QuantidadeGrupos DESC,
                Nome ASC
        ) AS posicao
    FROM Filtrado
)
SELECT
    UF,
    posicao,
    ClienteID,
    Nome,
    TipoPessoa,
    CASE 
        WHEN TipoPessoa = 'F' 
            THEN CONCAT(DATEDIFF(YEAR, DataNascimento, GETDATE()), ' anos')
        WHEN TipoPessoa = 'J'
            THEN Fantasia
    END AS InfoComplementar,
    TotalValor,
    QuantidadeVendas,
    QuantidadeProdutos,
    QuantidadeGrupos
FROM Ranqueado
WHERE posicao <= 3
ORDER BY UF, posicao