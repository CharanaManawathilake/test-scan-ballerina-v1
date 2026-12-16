import ballerina/test;

@test:Config {}
function testQuantity() {
    int quantity = checkpanic int:fromString("3");
    test:assertEquals(quantity, 3);
}
