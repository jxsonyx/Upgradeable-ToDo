// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {Initializable} from "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import {OwnableUpgradeable} from "@openzeppelin/contracts-upgradeable/access/OwnableUpgradeable.sol";
import {UUPSUpgradeable} from "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";

contract TodoV1 is Initializable, OwnableUpgradeable, UUPSUpgradeable {
    /// @custom:oz-upgrades-unsafe-allow constructor
    constructor() {
        _disableInitializers();
    }

    function initialize(address initialOwner) public initializer {
        __Ownable_init(initialOwner);
    }

    uint256 public constant MIN_DEADLINE_DURATION = 10 minutes;

    uint256 public todoCounter;

    enum Status {
        Pending,
        Done,
        Cancelled,
        Defaulted
    }

    struct TodoItem {
        uint256 id;
        address owner;
        string text;
        Status status;
        uint256 deadline;
    }

    mapping(uint256 => TodoItem) private todos;

    event TodoCreated(uint256 indexed id, address indexed owner, string text, uint256 deadline);
    event TodoUpdated(uint256 indexed id, string text, uint256 deadline);
    event TodoStatusChanged(uint256 indexed id, Status status);

    error EmptyText();
    error InvalidDeadline();
    error InvalidId();
    error Unauthorized();
    error NotPending(Status currentStatus);

    function _authorizeUpgrade(address newImplementation) internal override onlyOwner {}

    function createTodo(string calldata text, uint256 deadline) external returns (uint256 id) {
        if (bytes(text).length == 0) revert EmptyText();
        if (deadline <= block.timestamp + MIN_DEADLINE_DURATION) revert InvalidDeadline();

        id = ++todoCounter;
        todos[id] = TodoItem({id: id, owner: msg.sender, text: text, status: Status.Pending, deadline: deadline});

        emit TodoCreated(id, msg.sender, text, deadline);
    }

    function getTodo(uint256 id) external view returns (TodoItem memory todo) {
        todo = _getExistingTodo(id);
        todo.status = _effectiveStatus(todo);
    }

    function getTodoStatus(uint256 id) public view returns (Status) {
        return _effectiveStatus(_getExistingTodo(id));
    }

    function refreshTodoStatus(uint256 id) external returns (Status) {
        TodoItem storage todo = _getExistingTodoStorage(id);
        return _refreshStatus(todo, id);
    }

    function markAsDone(uint256 id) external returns (Status) {
        TodoItem storage todo = _getOwnedTodo(id);
        Status currentStatus = _refreshStatus(todo, id);

        if (currentStatus == Status.Defaulted) return currentStatus;
        if (currentStatus != Status.Pending) revert NotPending(currentStatus);

        todo.status = Status.Done;
        emit TodoStatusChanged(id, Status.Done);
        return Status.Done;
    }

    function updateTodo(uint256 id, string calldata text, uint256 deadline) external returns (Status) {
        TodoItem storage todo = _getOwnedTodo(id);
        Status currentStatus = _refreshStatus(todo, id);

        if (bytes(text).length == 0) revert EmptyText();
        if (deadline <= block.timestamp + MIN_DEADLINE_DURATION) revert InvalidDeadline();
        if (currentStatus == Status.Defaulted) return currentStatus;
        if (currentStatus != Status.Pending) revert NotPending(currentStatus);

        todo.text = text;
        todo.deadline = deadline;
        emit TodoUpdated(id, text, deadline);
        return Status.Pending;
    }

    function cancelTodo(uint256 id) external returns (Status) {
        TodoItem storage todo = _getOwnedTodo(id);
        Status currentStatus = _refreshStatus(todo, id);

        if (currentStatus == Status.Defaulted) return currentStatus;
        if (currentStatus != Status.Pending) revert NotPending(currentStatus);

        todo.status = Status.Cancelled;
        emit TodoStatusChanged(id, Status.Cancelled);
        return Status.Cancelled;
    }

    function _effectiveStatus(TodoItem memory todo) internal view returns (Status) {
        if (todo.status == Status.Pending && block.timestamp > todo.deadline) {
            return Status.Defaulted;
        }

        return todo.status;
    }

    function _refreshStatus(TodoItem storage todo, uint256 id) internal returns (Status) {
        if (todo.status == Status.Pending && block.timestamp > todo.deadline) {
            todo.status = Status.Defaulted;
            emit TodoStatusChanged(id, Status.Defaulted);
        }

        return todo.status;
    }

    function _getExistingTodo(uint256 id) internal view returns (TodoItem memory todo) {
        todo = todos[id];
        if (todo.id == 0) revert InvalidId();
    }

    function _getExistingTodoStorage(uint256 id) internal view returns (TodoItem storage todo) {
        todo = todos[id];
        if (todo.id == 0) revert InvalidId();
    }

    function _getOwnedTodo(uint256 id) internal view returns (TodoItem storage todo) {
        todo = _getExistingTodoStorage(id);
        if (todo.owner != msg.sender) revert Unauthorized();
    }
}
