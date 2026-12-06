component extends="base" {

    function run(qb, mockdata) {
        var overrides = {
            "envpokedexoverrides": super.getPokedexOverrides(),
            "leekducknamemap"    : super.getNameOverrides(),
            "enveventoverrides"  : super.getEventOverrides()
        };

        overrides.each((name, override) => {
            queryExecute(
                "
                INSERT INTO overrides (name, override)
                VALUES (:name, CAST(:override AS jsonb))
                ",
                {
                    name    : {value: name, cfsqltype: "varchar"},
                    override: {value: serializeJSON(override), cfsqltype: "varchar"}
                }
            );
        });
    }

}
