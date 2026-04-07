    // SPDX-License-Identifier: MIT
    pragma solidity ^0.8.26;

    import {Test} from "forge-std/Test.sol";
    import {Upgrades} from "openzeppelin-foundry-upgrades/Upgrades.sol";
    import {TodoV1} from "../src/ToDo.sol";

    contract TodoV1Test is Test {
        address proxy;
        TodoV1 todo;
        address owner;
        address jason;

        function setUp() public {
            owner = makeAddr("owner");
            jason = makeAddr("jason");

            vm.prank(owner);
            proxy = Upgrades.deployUUPSProxy("ToDo.sol:TodoV1", abi.encodeCall(TodoV1.initialize, (owner)));
            todo = TodoV1(proxy);
        }

        function test_initializesCorrectly() public {
            assertEq(todo.owner(), owner);
            assertEq(todo.todoCounter(), 0);
        }

        function test_cannotInitializeTwice() public {
            vm.expectRevert();
            todo.initialize(owner);
        }

        function test_onlyOwnerCanUpgrade() public {
            // deploy new impl first, outside the prank
            TodoV1 newUpgrade = new TodoV1();

            // now prank jason for the upgrade call only
            vm.prank(jason);
            vm.expectRevert();
            todo.upgradeToAndCall(address(newUpgrade), "");
        }

        function test_createTodo() public {
            uint256 deadline = block.timestamp + 1 hours;

            vm.prank(jason);
            uint256 id = todo.createTodo("Buy bread and egg", deadline);

            assertEq(id, 1);
            assertEq(todo.todoCounter(), 1);

            TodoV1.TodoItem memory item = todo.getTodo(1);
            assertEq(item.id, 1);
            assertEq(item.owner, jason);
            assertEq(item.text, "Buy bread and egg");
            assertEq(item.deadline, deadline);
            assertEq(uint256(item.status), uint256(TodoV1.Status.Pending));
        }

        function test_createTodo_revertsOnEmptyText() public {
            uint256 deadline = block.timestamp + 1 hours;

            vm.prank(jason);
            vm.expectRevert(TodoV1.EmptyText.selector);
            todo.createTodo("", deadline);
        }

        function test_createTodo_revertsOnInvalidDeadline() public {
            vm.prank(jason);
            vm.expectRevert(TodoV1.InvalidDeadline.selector);
            todo.createTodo("Buy groceries", block.timestamp + 5 minutes);
        }

        function test_markAsDone() public {
            uint256 deadline = block.timestamp + 1 hours;

            vm.startPrank(jason);
            uint256 id = todo.createTodo("Buy groceries", deadline);
            TodoV1.Status status = todo.markAsDone(id);
            vm.stopPrank();

            assertEq(uint256(status), uint256(TodoV1.Status.Done));
            assertEq(uint256(todo.getTodo(id).status), uint256(TodoV1.Status.Done));
        }

        //Write more testss!!!!
    }
