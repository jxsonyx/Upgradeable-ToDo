// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {Test} from "forge-std/Test.sol";
import {Upgrades} from "openzeppelin-foundry-upgrades/Upgrades.sol";
import {TodoV1} from "../src/ToDo.sol";
import {TodoV2} from "../src/TodoV2.sol";

contract TodoV2Test is Test {
    address proxy;
    TodoV1 todoV1;
    TodoV2 todoV2;
    address owner;
    address jason;

    function setUp() public {
        owner = makeAddr("owner");
        jason = makeAddr("jason");

        // deploy V1 proxy first
        vm.startPrank(owner);
        proxy = Upgrades.deployUUPSProxy("ToDo.sol:TodoV1", abi.encodeCall(TodoV1.initialize, (owner)));
        vm.stopPrank();
        todoV1 = TodoV1(proxy);

        // upgrade to V2
        vm.startPrank(owner);
        Upgrades.upgradeProxy(proxy, "TodoV2.sol:TodoV2", "", owner);
        vm.stopPrank();
        todoV2 = TodoV2(proxy);
    }

    function test_V1StatePreservedAfterUpgrade() public {
        // create a todo on V1 first
        uint256 deadline = block.timestamp + 1 hours;
        vm.prank(jason);
        uint256 id = todoV1.createTodo("Wash clothes", deadline);

        // upgrade to V2
        vm.startPrank(owner);
        Upgrades.upgradeProxy(proxy, "TodoV2.sol:TodoV2", "", owner);
        vm.stopPrank();
        todoV2 = TodoV2(proxy);

        // V1 state should still be intact on V2
        TodoV2.TodoItem memory item = todoV2.getTodo(id);
        assertEq(item.id, id);
        assertEq(item.owner, jason);
        assertEq(item.text, "Wash clothes");
        assertEq(item.deadline, deadline);
        assertEq(uint256(item.status), uint256(TodoV1.Status.Pending));
        assertEq(todoV2.todoCounter(), 1);
    }

    function test_setPriority() public {
        uint256 deadline = block.timestamp + 1 hours;

        vm.prank(jason);
        uint256 id = todoV2.createTodo("Go for Choir Practice", deadline);

        vm.prank(jason);
        TodoV2.Priority priority = todoV2.setTodoPriority(id, TodoV2.Priority.High);

        assertEq(uint256(priority), uint256(TodoV2.Priority.High));
        assertEq(uint256(todoV2.getTodoPriority(id)), uint256(TodoV2.Priority.High));
    }

    function test_defaultPriorityIsLow() public {
        uint256 deadline = block.timestamp + 1 hours;

        vm.prank(jason);
        uint256 id = todoV2.createTodo("Do my assignment", deadline);

        assertEq(uint256(todoV2.getTodoPriority(id)), uint256(TodoV2.Priority.Low));
    }
}
