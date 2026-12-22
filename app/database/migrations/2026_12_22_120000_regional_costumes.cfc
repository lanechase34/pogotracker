component {

    /**
     * Regional form costumes were scraped under their base form's name, e.g. Paldean Wooper's Holiday Attire as Wooper
     * Renamed in place so the pokemon ids, and every registration pointing at them, are kept
     */
    function up(schema, qb) {
        getCostumes().each((costume) => {
            queryExecute(
                "
                UPDATE pokemon
                SET name = :newname, formtype = :region, form = true, generation = :generation, ses = :newses, sprite = :newsprite
                WHERE ses = :oldses AND name = :oldname AND costume = true
                ",
                {
                    newname   : {value: "#costume.region# #costume.name#", cfsqltype: "varchar"},
                    region    : {value: costume.region, cfsqltype: "varchar"},
                    generation: {
                        value    : costume.generation,
                        cfsqltype: "decimal",
                        scale    : 1
                    },
                    newses   : {value: "#costume.number#-#costume.region#-#costume.costume#", cfsqltype: "varchar"},
                    newsprite: {
                        value    : "#costume.number#_#costume.region# #costume.name#_#costume.costume#",
                        cfsqltype: "varchar"
                    },
                    oldses : {value: "#costume.number#-#costume.costume#", cfsqltype: "varchar"},
                    oldname: {value: costume.name, cfsqltype: "varchar"}
                }
            );
        });
    }

    function down(schema, qb) {
        getCostumes().each((costume) => {
            queryExecute(
                "
                UPDATE pokemon
                SET name = :oldname, formtype = '', form = false, generation = :generation, ses = :oldses, sprite = :oldsprite
                WHERE ses = :newses AND costume = true
                ",
                {
                    oldname   : {value: costume.name, cfsqltype: "varchar"},
                    generation: {
                        value    : costume.oldgeneration,
                        cfsqltype: "decimal",
                        scale    : 1
                    },
                    oldses   : {value: "#costume.number#-#costume.costume#", cfsqltype: "varchar"},
                    oldsprite: {value: "#costume.number#_#costume.name#_#costume.costume#", cfsqltype: "varchar"},
                    newses   : {value: "#costume.number#-#costume.region#-#costume.costume#", cfsqltype: "varchar"}
                }
            );
        });
    }

    private array function getCostumes() {
        return [
            {
                number       : 77,
                name         : "Ponyta",
                region       : "Galarian",
                costume      : "Meloetta-hat",
                generation   : 8,
                oldgeneration: 1
            },
            {
                number       : 194,
                name         : "Wooper",
                region       : "Paldean",
                costume      : "Holiday-attire",
                generation   : 9,
                oldgeneration: 2
            },
            {
                number       : 222,
                name         : "Corsola",
                region       : "Galarian",
                costume      : "Pink-sunglasses",
                generation   : 8,
                oldgeneration: 2
            },
            {
                number       : 263,
                name         : "Zigzagoon",
                region       : "Galarian",
                costume      : "Meloetta-hat",
                generation   : 8,
                oldgeneration: 3
            }
        ];
    }

}
