// SPDX-License-Identifier: MIT
pragma solidity =0.8.24;

import { ActionBase } from "../ActionBase.sol";
import { ISymbioticVaultV2 } from "../../interfaces/protocols/symbiotic/ISymbioticVaultV2.sol";
import {
    ISymbioticWithdrawalQueue
} from "../../interfaces/protocols/symbiotic/ISymbioticWithdrawalQueue.sol";

/// @title Fills a Symbiotic V2 vault withdrawal queue from available vault liquidity
/// @notice Filling is permissionless and liquidity-driven, so it can fill 0 shares
contract SymbioticQueueFill is ActionBase {
    /// @param vault - address of the Symbiotic V2 vault
    struct Params {
        address vault;
    }

    /// @inheritdoc ActionBase
    function executeAction(
        bytes memory _callData,
        bytes32[] memory _subData,
        uint8[] memory _paramMapping,
        bytes32[] memory _returnValues
    ) public payable virtual override returns (bytes32) {
        Params memory inputData = parseInputs(_callData);

        inputData.vault =
            _parseParamAddr(inputData.vault, _paramMapping[0], _subData, _returnValues);

        (uint256 assets, bytes memory logData) = _fill(inputData);
        emit ActionEvent("SymbioticQueueFill", logData);
        return bytes32(assets);
    }

    /// @inheritdoc ActionBase
    function executeActionDirect(bytes memory _callData) public payable override {
        Params memory inputData = parseInputs(_callData);
        (, bytes memory logData) = _fill(inputData);
        logger.logActionDirectEvent("SymbioticQueueFill", logData);
    }

    /// @inheritdoc ActionBase
    function actionType() public pure virtual override returns (uint8) {
        return uint8(ActionType.STANDARD_ACTION);
    }

    //////////////////////////// ACTION LOGIC ////////////////////////////

    function _fill(Params memory _inputData)
        internal
        returns (uint256 assets, bytes memory logData)
    {
        ISymbioticWithdrawalQueue queue =
            ISymbioticWithdrawalQueue(ISymbioticVaultV2(_inputData.vault).withdrawalQueue());

        (assets,) = queue.fill();

        logData = abi.encode(_inputData, assets);
    }

    function parseInputs(bytes memory _callData) public pure returns (Params memory inputData) {
        inputData = abi.decode(_callData, (Params));
    }
}
