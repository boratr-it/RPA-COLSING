WITH D AS (   -- 조회 기간: 파라미터가 비어 있으면 전월 1일~말일
    SELECT
        ISNULL(NULLIF(@dtFrom, ''),
               CONVERT(CHAR(8), DATEADD(MONTH, DATEDIFF(MONTH, 0, GETDATE()) - 1, 0), 112)) AS DT_FROM,
        ISNULL(NULLIF(@dtTo, ''),
               CONVERT(CHAR(8), DATEADD(DAY, -1, DATEADD(MONTH, DATEDIFF(MONTH, 0, GETDATE()), 0)), 112)) AS DT_TO
),
S AS (        -- 사업자번호 + 거래처코드별 매출 합계
    SELECT  ISNULL(NULLIF(LTRIM(RTRIM(
                REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(si.NO_BIZAREA,
                    '-', ''), ' ', ''), CHAR(9), ''), CHAR(10), ''), CHAR(13), '')
            )), ''), '미등록_' + ISNULL(si.CD_PARTNER, '')) AS NO_BIZAREA,
            LTRIM(RTRIM(ISNULL(si.CD_PARTNER, '(코드없음)'))) AS CD_PARTNER,
            SUM(si.AM_K) AS AM_K,
            COUNT(*)     AS CNT_IV
    FROM SA_IVH si
    CROSS JOIN D
    WHERE si.CD_COMPANY = 'BORATR'
      AND si.DT_PROCESS BETWEEN D.DT_FROM AND D.DT_TO
    GROUP BY ISNULL(NULLIF(LTRIM(RTRIM(
                REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(si.NO_BIZAREA,
                    '-', ''), ' ', ''), CHAR(9), ''), CHAR(10), ''), CHAR(13), '')
            )), ''), '미등록_' + ISNULL(si.CD_PARTNER, '')),
             LTRIM(RTRIM(ISNULL(si.CD_PARTNER, '(코드없음)')))
)
SELECT  A.NO_BIZAREA,                                   -- 사업자번호
        (SELECT TOP 1 p.LN_PARTNER
         FROM S B2
         JOIN MA_PARTNER p
           ON p.CD_COMPANY = 'BORATR'
          AND LTRIM(RTRIM(p.CD_PARTNER)) = B2.CD_PARTNER
         WHERE B2.NO_BIZAREA = A.NO_BIZAREA
         ORDER BY B2.AM_K DESC)                AS NM_BIZAREA,
        SUM(A.AM_K)   AS AM_K,                          -- 공급가액 합계
        COUNT(*)      AS CNT_PARTNER,                   -- 묶인 거래처 수
        STUFF((
            SELECT ',' + B.CD_PARTNER
            FROM S B
            WHERE B.NO_BIZAREA = A.NO_BIZAREA
            ORDER BY B.CD_PARTNER
            FOR XML PATH(''), TYPE
        ).value('.', 'NVARCHAR(MAX)'), 1, 1, '') AS CD_PARTNER_LIST,   -- 속한 거래처코드
        SUM(A.CNT_IV) AS CNT_IV,                        -- 계산서 건수
        (SELECT DT_FROM FROM D) AS DT_FROM,             -- 실제 조회된 기간
        (SELECT DT_TO   FROM D) AS DT_TO
FROM S A
WHERE (@noBizarea = '' OR A.NO_BIZAREA = @noBizarea)  -- 비우면 전체, 넣으면 해당 사업자번호만
GROUP BY A.NO_BIZAREA
ORDER BY AM_K DESC;