// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {TodoV1} from "./ToDo.sol";

/// @custom:oz-upgrades-from TodoV1
contract TodoV2 is TodoV1 {
    enum Priority {
        Low,
        Medium,
        High
    }

    mapping(uint256 => Priority) public todoPriority;

    function setTodoPriority(uint256 id, Priority priority) external returns (Priority) {
        _getOwnedTodo(id);
        todoPriority[id] = priority;
        return priority;
    }

    function getTodoPriority(uint256 id) external view returns (Priority) {
        _getExistingTodo(id);
        return todoPriority[id];
    }
}
