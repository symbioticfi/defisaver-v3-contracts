// SPDX-License-Identifier: MIT
pragma solidity =0.8.24;

import { ActionBase } from "../ActionBase.sol";
import { ISymbioticVaultV2 } from "../../interfaces/protocols/symbiotic/ISymbioticVaultV2.sol";
import {
    ISymbioticWithdrawalQueue
} from "../../interfaces/protocols/symbiotic/ISymbioticWithdrawalQueue.sol";

/// @title Claims filled assets from a Symbiotic V2 vault withdrawal request
/// @notice User's wallet must own the ERC-721 withdrawal request token
/// @notice Claims are partial-fill aware and repeatable until the request is fully claimed
contract SymbioticClaim is ActionBase {
    /// @param vault - address of the Symbiotic V2 vault
    /// @param tokenId - id of the ERC-721 withdrawal request token owned by user's wallet
    /// @param to - address that receives the claimed underlying assets, defaults to user's wallet
    struct Params {
        address vault;
        uint256 tokenId;
        address to;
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
        inputData.tokenId =
            _parseParamUint(inputData.tokenId, _paramMapping[1], _subData, _returnValues);
        inputData.to = _parseParamAddr(inputData.to, _paramMapping[2], _subData, _returnValues);

        (uint256 assets, bytes memory logData) = _claim(inputData);
        emit ActionEvent("SymbioticClaim", logData);
        return bytes32(assets);
    }

    /// @inheritdoc ActionBase
    function executeActionDirect(bytes memory _callData) public payable override {
        Params memory inputData = parseInputs(_callData);
        (, bytes memory logData) = _claim(inputData);
        logger.logActionDirectEvent("SymbioticClaim", logData);
    }

    /// @inheritdoc ActionBase
    function actionType() public pure virtual override returns (uint8) {
        return uint8(ActionType.STANDARD_ACTION);
    }

    //////////////////////////// ACTION LOGIC ////////////////////////////

    function _claim(Params memory _inputData)
        internal
        returns (uint256 assets, bytes memory logData)
    {
        ISymbioticWithdrawalQueue queue = ISymbioticWithdrawalQueue(
            ISymbioticVaultV2(_inputData.vault).withdrawalQueue()
        );

        if (_inputData.to == address(0)) {
            _inputData.to = address(this);
        }

        (assets,) = queue.claim(_inputData.tokenId, _inputData.to);

        logData = abi.encode(_inputData, assets);
    }

    function parseInputs(bytes memory _callData) public pure returns (Params memory inputData) {
        inputData = abi.decode(_callData, (Params));
    }
}
